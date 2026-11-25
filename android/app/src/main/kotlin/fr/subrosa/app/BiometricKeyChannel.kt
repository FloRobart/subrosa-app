package fr.subrosa.app

import android.app.Activity
import android.content.Context
import android.content.SharedPreferences
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * Composite key of the vault kept behind the biometrics, see
 * lib/data/services/security/biometric_key_channel.dart.
 *
 * The key is encrypted with an AES key of the Android Keystore that can only be used for one
 * operation after a strong biometric authentication: every read shows the prompt of the system,
 * bound to the decryption itself (CryptoObject). Nothing stays decrypted between two unlocks,
 * unlike a key whose authentication lasts for a while, and the Keystore key becomes unusable
 * for good when the enrolled biometrics change.
 */
object BiometricKeyChannel {
    private const val CHANNEL_NAME = "fr.subrosa.app/biometric_key"

    private const val KEYSTORE_PROVIDER = "AndroidKeyStore"
    private const val KEYSTORE_ALIAS = "subrosa_biometric_vault_key"
    private const val CIPHER_TRANSFORMATION = "AES/GCM/NoPadding"
    private const val GCM_TAG_LENGTH_BITS = 128
    private const val AES_KEY_SIZE_BITS = 256

    /* The encrypted key and its initialization vector are useless without the Keystore key */
    private const val PREFERENCES_NAME = "subrosa_biometric_key"
    private const val ENCRYPTED_KEY_PREFERENCE = "encrypted_vault_key"
    private const val INITIALIZATION_VECTOR_PREFERENCE = "initialization_vector"

    /* Error codes read by the Dart side */
    private const val ERROR_CANCELLED = "cancelled"
    private const val ERROR_INVALIDATED = "invalidated"
    private const val ERROR_UNAVAILABLE = "unavailable"

    /** Texts of the biometric prompt, given by Dart. */
    private class PromptTexts(val title: String, val subtitle: String, val negativeButton: String)

    /** The vault key encrypted by the Keystore key, with the initialization vector of GCM. */
    private class EncryptedVaultKey(val encryptedKey: ByteArray, val initializationVector: ByteArray)

    /**
     * Answers the call of Dart exactly once: the negative button and the errors of the prompt
     * may both report the end of the same prompt.
     */
    private class SingleReply(private val result: MethodChannel.Result) {
        private var replied = false

        fun success(value: Any?) {
            if (replied) {
                return
            }
            replied = true
            result.success(value)
        }

        fun error(code: String, message: String) {
            if (replied) {
                return
            }
            replied = true
            result.error(code, message, null)
        }
    }

    /** Registers the method channel on the Flutter engine of an activity. */
    fun register(activity: Activity, flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "storeKey" -> storeKey(activity, call, SingleReply(result))
                    "readKey" -> readKey(activity, call, SingleReply(result))
                    "deleteKey" -> {
                        deleteKey(activity)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /*=======*/
    /* STORE */
    /*=======*/
    /**
     * Encrypts the vault key with a new Keystore key, after a biometric authentication.
     * A device without strong biometrics cannot create such a key: the error is "unavailable".
     */
    private fun storeKey(activity: Activity, call: MethodCall, reply: SingleReply) {
        val vaultKey = call.argument<ByteArray>("key")
        if (vaultKey == null) {
            reply.error(ERROR_UNAVAILABLE, "No key to store")
            return
        }

        val cipher = try {
            /* A new Keystore key makes the value stored with the previous one useless: both go */
            deleteKey(activity)
            Cipher.getInstance(CIPHER_TRANSFORMATION).apply {
                init(Cipher.ENCRYPT_MODE, createKeystoreKey())
            }
        } catch (error: Exception) {
            vaultKey.fill(0)
            reply.error(ERROR_UNAVAILABLE, error.javaClass.simpleName)
            return
        }

        authenticate(activity, cipher, promptTextsOf(call), reply) { authenticatedCipher ->
            val encryptedKey = authenticatedCipher.doFinal(vaultKey)
            vaultKey.fill(0)
            saveEncryptedKey(activity, EncryptedVaultKey(encryptedKey, authenticatedCipher.iv))
            reply.success(null)
        }
    }

    /** Creates the Keystore key, which needs a strong biometric authentication for every use. */
    private fun createKeystoreKey(): SecretKey {
        val specBuilder = KeyGenParameterSpec.Builder(
            KEYSTORE_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(AES_KEY_SIZE_BITS)
            .setUserAuthenticationRequired(true)
            .setInvalidatedByBiometricEnrollment(true)
        requireStrongBiometricsForEveryUse(specBuilder)

        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, KEYSTORE_PROVIDER)
        generator.init(specBuilder.build())
        return generator.generateKey()
    }

    /**
     * Every use of the key needs its own authentication, with a strong biometric only: neither
     * the PIN of the device nor an authentication made a moment earlier can unlock it.
     */
    private fun requireStrongBiometricsForEveryUse(specBuilder: KeyGenParameterSpec.Builder) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            specBuilder.setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG)
            return
        }

        /* Before Android 11, -1 means: a biometric authentication for every use of the key */
        @Suppress("DEPRECATION")
        specBuilder.setUserAuthenticationValidityDurationSeconds(-1)
    }

    /*======*/
    /* READ */
    /*======*/
    /**
     * Decrypts the vault key after a biometric authentication. A key that is missing, or that
     * the Keystore invalidated (enrolled biometrics changed), is reported as "invalidated".
     */
    private fun readKey(activity: Activity, call: MethodCall, reply: SingleReply) {
        val storedKey = loadEncryptedKey(activity)
        val keystoreKey = loadKeystoreKey()
        if (storedKey == null || keystoreKey == null) {
            reply.error(ERROR_INVALIDATED, "No biometric key")
            return
        }

        val cipher = try {
            Cipher.getInstance(CIPHER_TRANSFORMATION).apply {
                init(Cipher.DECRYPT_MODE, keystoreKey, GCMParameterSpec(GCM_TAG_LENGTH_BITS, storedKey.initializationVector))
            }
        } catch (error: KeyPermanentlyInvalidatedException) {
            reply.error(ERROR_INVALIDATED, "The enrolled biometrics changed")
            return
        } catch (error: Exception) {
            reply.error(ERROR_INVALIDATED, error.javaClass.simpleName)
            return
        }

        authenticate(activity, cipher, promptTextsOf(call), reply) { authenticatedCipher ->
            val vaultKey = authenticatedCipher.doFinal(storedKey.encryptedKey)
            reply.success(vaultKey)
            /* The codec copied the key into the message sent to Dart */
            vaultKey.fill(0)
        }
    }

    /*========*/
    /* DELETE */
    /*========*/
    /** Forgets the encrypted key and the Keystore key. Never shows a prompt. */
    private fun deleteKey(context: Context) {
        preferencesOf(context).edit().clear().commit()
        deleteKeystoreKey()
    }

    /*================*/
    /* AUTHENTICATION */
    /*================*/
    /**
     * Shows the biometric prompt bound to [cipher], then gives the authenticated cipher to
     * [onAuthenticated]. A failed attempt leaves the prompt shown for another try: only its end
     * (success, cancellation, lockout, error) answers Dart.
     */
    private fun authenticate(
        activity: Activity,
        cipher: Cipher,
        texts: PromptTexts,
        reply: SingleReply,
        onAuthenticated: (Cipher) -> Unit,
    ) {
        val callback = object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(authenticationResult: BiometricPrompt.AuthenticationResult) {
                val authenticatedCipher = authenticationResult.cryptoObject?.cipher
                if (authenticatedCipher == null) {
                    reply.error(ERROR_INVALIDATED, "No cipher after the authentication")
                    return
                }

                runWithAuthenticatedCipher(authenticatedCipher, reply, onAuthenticated)
            }

            override fun onAuthenticationError(errorCode: Int, errorMessage: CharSequence) {
                reply.error(errorCodeOf(errorCode), errorMessage.toString())
            }
        }

        val prompt = buildPrompt(activity, texts) {
            reply.error(ERROR_CANCELLED, "Cancelled by the user")
        }
        prompt.authenticate(BiometricPrompt.CryptoObject(cipher), CancellationSignal(), activity.mainExecutor, callback)
    }

    /** A cipher that fails once authenticated means a corrupted or replaced key: it is invalidated. */
    private fun runWithAuthenticatedCipher(cipher: Cipher, reply: SingleReply, onAuthenticated: (Cipher) -> Unit) {
        try {
            onAuthenticated(cipher)
        } catch (error: Exception) {
            reply.error(ERROR_INVALIDATED, error.javaClass.simpleName)
        }
    }

    private fun buildPrompt(activity: Activity, texts: PromptTexts, onNegativeButton: () -> Unit): BiometricPrompt {
        val builder = BiometricPrompt.Builder(activity)
            .setTitle(texts.title)
            .setSubtitle(texts.subtitle)
            .setConfirmationRequired(false)
            .setNegativeButton(texts.negativeButton, activity.mainExecutor) { _, _ -> onNegativeButton() }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            builder.setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
        }
        return builder.build()
    }

    /**
     * Only a device without strong biometrics makes the key unusable. Every other error of the
     * prompt (cancellation, delay, lockout, sensor busy) leaves the key in place: the master
     * password stays available, and the biometrics work again at the next unlock.
     */
    private fun errorCodeOf(promptErrorCode: Int): String {
        val noBiometrics = promptErrorCode == BiometricPrompt.BIOMETRIC_ERROR_NO_BIOMETRICS ||
            promptErrorCode == BiometricPrompt.BIOMETRIC_ERROR_HW_NOT_PRESENT
        if (noBiometrics) {
            return ERROR_UNAVAILABLE
        }

        return ERROR_CANCELLED
    }

    private fun promptTextsOf(call: MethodCall): PromptTexts {
        return PromptTexts(
            title = call.argument<String>("title") ?: "",
            subtitle = call.argument<String>("subtitle") ?: "",
            negativeButton = call.argument<String>("negativeButton") ?: "",
        )
    }

    /*==========*/
    /* KEYSTORE */
    /*==========*/
    private fun keystore(): KeyStore {
        return KeyStore.getInstance(KEYSTORE_PROVIDER).apply { load(null) }
    }

    private fun loadKeystoreKey(): SecretKey? {
        return try {
            keystore().getKey(KEYSTORE_ALIAS, null) as? SecretKey
        } catch (error: Exception) {
            null
        }
    }

    private fun deleteKeystoreKey() {
        try {
            keystore().deleteEntry(KEYSTORE_ALIAS)
        } catch (error: Exception) {
            /* A key that cannot be deleted cannot be used either: the stored value is gone */
        }
    }

    /*=========*/
    /* STORAGE */
    /*=========*/
    private fun preferencesOf(context: Context): SharedPreferences {
        return context.applicationContext.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
    }

    /** Written at once (commit): Dart is told the key is stored only once it is on the disk. */
    private fun saveEncryptedKey(context: Context, vaultKey: EncryptedVaultKey) {
        preferencesOf(context).edit()
            .putString(ENCRYPTED_KEY_PREFERENCE, Base64.encodeToString(vaultKey.encryptedKey, Base64.NO_WRAP))
            .putString(INITIALIZATION_VECTOR_PREFERENCE, Base64.encodeToString(vaultKey.initializationVector, Base64.NO_WRAP))
            .commit()
    }

    private fun loadEncryptedKey(context: Context): EncryptedVaultKey? {
        val preferences = preferencesOf(context)
        val encryptedKey = preferences.getString(ENCRYPTED_KEY_PREFERENCE, null) ?: return null
        val initializationVector = preferences.getString(INITIALIZATION_VECTOR_PREFERENCE, null) ?: return null

        return EncryptedVaultKey(
            Base64.decode(encryptedKey, Base64.NO_WRAP),
            Base64.decode(initializationVector, Base64.NO_WRAP),
        )
    }
}
