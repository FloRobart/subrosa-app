package fr.subrosa.app

import android.app.Activity
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PersistableBundle
import android.view.WindowManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

/**
 * Native features exposed to Dart, see lib/data/services/security/platform_channel_service.dart:
 * the screen protection, the clipboard flag that hides copied secrets, the removal of a copied
 * secret from the clipboard, and the alarm that locks the vault left in the background.
 *
 * The removal is scheduled here rather than in Dart: Android 10+ hides the clipboard from an
 * application without focus, so Dart cannot tell whether the clipboard still holds the secret,
 * and a Dart timer dies with the Flutter engine when the activity is destroyed. This object
 * outlives the activities, so its timer survives them as long as the process runs. An alarm of
 * Android doubles the timer for the process that is frozen or killed, see [SecurityAlarms].
 */
object PlatformChannel {
    private const val CHANNEL_NAME = "fr.subrosa.app/platform"

    /** Method called on the Dart side when the alarm of the background lock fires. */
    private const val LOCK_METHOD = "lockAfterBackgroundDelay"
    private const val PREFERENCES_NAME = "subrosa_platform"
    private const val SCREEN_PROTECTION_KEY = "screen_protection_enabled"

    /** Label of every clip copied by SubRosa: a clip with another label belongs to the user. */
    private const val CLIP_LABEL = "SubRosa"

    /* Same value as ClipDescription.EXTRA_IS_SENSITIVE, which only exists from Android 13 */
    private const val EXTRA_IS_SENSITIVE = "android.content.extra.IS_SENSITIVE"

    /* The channel handlers, the delayed removal and the clip listener all run on the main thread */
    private val mainThreadHandler = Handler(Looper.getMainLooper())

    /** The removal waiting for its delay, at most one at a time. */
    private var pendingClipboardClear: Runnable? = null

    /** The listener registered after a copy, with the clipboard it was registered on. */
    private var foreignClipWatch: ForeignClipWatch? = null

    private class ForeignClipWatch(
        val clipboard: ClipboardManager,
        val listener: ClipboardManager.OnPrimaryClipChangedListener,
    )

    /** The channel of each running Flutter engine: the application window, the autofill window. */
    private val channelsByEngine = mutableMapOf<FlutterEngine, MethodChannel>()

    /** Registers the method channel on the Flutter engine of an activity. */
    fun register(activity: Activity, flutterEngine: FlutterEngine) {
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        channelsByEngine[flutterEngine] = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "setSecureScreen" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    setScreenProtection(activity, enabled)
                    result.success(null)
                }
                "copyToClipboard" -> {
                    val text = call.argument<String>("text") ?: ""
                    val isSensitive = call.argument<Boolean>("isSensitive") ?: false
                    copyToClipboard(clipboardManagerOf(activity), text, isSensitive)
                    result.success(null)
                }
                "clearClipboard" -> {
                    clearClipboardNow(activity)
                    result.success(null)
                }
                "scheduleClipboardClear" -> {
                    /* Dart sends an int, received as Integer or Long depending on its size */
                    val delayMs = call.argument<Number>("delayMs")?.toLong() ?: 0L
                    scheduleClipboardClear(activity, delayMs)
                    result.success(null)
                }
                "cancelClipboardClear" -> {
                    cancelClipboardClear(activity)
                    result.success(null)
                }
                "scheduleBackgroundLock" -> {
                    val delayMs = call.argument<Number>("delayMs")?.toLong() ?: 0L
                    SecurityAlarms.schedule(activity, SecurityAlarms.ACTION_LOCK_VAULT, delayMs)
                    result.success(null)
                }
                "cancelBackgroundLock" -> {
                    SecurityAlarms.cancel(activity, SecurityAlarms.ACTION_LOCK_VAULT)
                    result.success(null)
                }
                "getSigningCertificates" -> {
                    val packageName = call.argument<String>("packageName") ?: ""
                    result.success(signingCertificatesOf(activity, packageName))
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Forgets the channel of a Flutter engine that its activity is destroying. */
    fun unregister(flutterEngine: FlutterEngine) {
        channelsByEngine.remove(flutterEngine)
    }

    /*=================*/
    /* BACKGROUND LOCK */
    /*=================*/
    /**
     * The delay of the background lock elapsed while the timer of Dart could not run: asks every
     * window to lock its vault, then calls [onDone] once they all answered. Must be called on
     * the main thread, like every call to a method channel. A process started for the alarm has
     * no window, and no vault in memory: [onDone] is called at once.
     */
    fun lockVaults(onDone: () -> Unit) {
        val channels = channelsByEngine.values.toList()
        var pendingAnswers = channels.size
        if (pendingAnswers == 0) {
            onDone()
            return
        }

        fun countAnswer() {
            pendingAnswers--
            if (pendingAnswers == 0) onDone()
        }
        channels.forEach { channel ->
            channel.invokeMethod(LOCK_METHOD, null, object : MethodChannel.Result {
                override fun success(result: Any?) = countAnswer()

                override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) = countAnswer()

                /* A window that does not lock by itself, or whose Dart side is not listening yet */
                override fun notImplemented() = countAnswer()
            })
        }
    }

    /*=====================*/
    /* SIGNATURE OF AN APP */
    /*=====================*/
    /**
     * The SHA-256 digests, in lowercase hexadecimal, of the certificates that signed the
     * application installed as [packageName]: what proves that a browser is the real one, when
     * its package name alone can be taken by any application. Empty when no such application is
     * installed, or visible to SubRosa.
     *
     * An application signed by several certificates reports them all. Otherwise the history of
     * its certificate is reported: a developer who changed certificate proved the change with
     * the previous one, which stays a valid proof of who signed.
     */
    private fun signingCertificatesOf(context: Context, packageName: String): List<String> {
        val signingInfo = try {
            context.packageManager
                .getPackageInfo(packageName, PackageManager.GET_SIGNING_CERTIFICATES)
                .signingInfo
        } catch (error: PackageManager.NameNotFoundException) {
            null
        } ?: return emptyList()

        val certificates = if (signingInfo.hasMultipleSigners()) {
            signingInfo.apkContentsSigners
        } else {
            signingInfo.signingCertificateHistory
        }

        return certificates.orEmpty().map { certificate -> sha256Hex(certificate.toByteArray()) }
    }

    private fun sha256Hex(bytes: ByteArray): String {
        return MessageDigest.getInstance("SHA-256")
            .digest(bytes)
            .joinToString(separator = "") { byte -> "%02x".format(byte) }
    }

    /*===================*/
    /* SCREEN PROTECTION */
    /*===================*/
    /**
     * Applies the protection chosen by the user before the first frame of Flutter is drawn,
     * so that the splash screen is protected too. Enabled until the user disables it.
     */
    fun applySavedScreenProtection(activity: Activity) {
        val preferences = activity.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
        setScreenProtection(activity, preferences.getBoolean(SCREEN_PROTECTION_KEY, true))
    }

    /** Forbids screenshots and hides the content in the recent applications. */
    private fun setScreenProtection(activity: Activity, enabled: Boolean) {
        activity.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(SCREEN_PROTECTION_KEY, enabled)
            .apply()

        if (enabled) {
            activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
            return
        }
        activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }

    /*===========*/
    /* CLIPBOARD */
    /*===========*/
    /**
     * The clipboard of the application context: the pending removal must not keep an activity
     * alive after it is destroyed, the listener must be removed from the same instance it was
     * added to, and the alarm receiver has no activity at all.
     */
    private fun clipboardManagerOf(context: Context): ClipboardManager {
        return context.applicationContext
            .getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
    }

    /**
     * Copies a text. A sensitive text is flagged so that Android 13+ does not show it in the
     * clipboard preview and keyboards do not keep it in their history.
     */
    private fun copyToClipboard(clipboard: ClipboardManager, text: String, isSensitive: Boolean) {
        val clip = ClipData.newPlainText(CLIP_LABEL, text)
        if (isSensitive) {
            clip.description.extras = PersistableBundle().apply {
                putBoolean(EXTRA_IS_SENSITIVE, true)
            }
        }
        clipboard.setPrimaryClip(clip)
    }

    /**
     * Removes our clip after [delayMs], unless the user copies something else in between.
     * Only one removal is pending at a time: a new copy replaces the previous schedule.
     *
     * The removal is scheduled twice: on a timer of the process, on time while the process runs,
     * and on an alarm of Android, which still fires when the process was frozen or killed (the
     * user swiped SubRosa away from the recent applications). The first one to fire cancels the
     * other, so that a clip the user copied later is never emptied by the second one.
     */
    private fun scheduleClipboardClear(context: Context, delayMs: Long) {
        val applicationContext = context.applicationContext
        cancelClipboardClear(applicationContext)

        val clearRunnable = Runnable { clearClipboardNow(applicationContext) }
        pendingClipboardClear = clearRunnable
        mainThreadHandler.postDelayed(clearRunnable, delayMs)
        SecurityAlarms.schedule(applicationContext, SecurityAlarms.ACTION_CLEAR_CLIPBOARD, delayMs)

        watchForeignClips(applicationContext)
    }

    /** Forgets the pending removal: the vault locks, or a value that is not secret is copied. */
    private fun cancelClipboardClear(context: Context) {
        pendingClipboardClear?.let { mainThreadHandler.removeCallbacks(it) }
        pendingClipboardClear = null
        SecurityAlarms.cancel(context, SecurityAlarms.ACTION_CLEAR_CLIPBOARD)
        stopWatchingForeignClips()
    }

    /**
     * Removes our clip at once: its delay elapsed (timer of the process or alarm of Android), or
     * the vault locks. The pending removal is no longer needed.
     */
    fun clearClipboardNow(context: Context) {
        cancelClipboardClear(context)
        clearClipboardUnlessForeign(clipboardManagerOf(context))
    }

    /**
     * Watches the clipboard after a copy. Android only tells the application that has the
     * focus (or the keyboard) that the clip changed: while SubRosa is in the foreground, a
     * clip copied elsewhere cancels the pending removal so that it is not wiped. In the
     * background the listener stays silent and the removal decides on its own, see
     * [clearClipboardUnlessForeign].
     */
    private fun watchForeignClips(applicationContext: Context) {
        val clipboard = clipboardManagerOf(applicationContext)
        val listener = ClipboardManager.OnPrimaryClipChangedListener {
            /* Our own copies trigger the listener too: only a foreign clip cancels the removal */
            if (holdsOurClip(clipboard) == false) {
                cancelClipboardClear(applicationContext)
            }
        }
        clipboard.addPrimaryClipChangedListener(listener)
        foreignClipWatch = ForeignClipWatch(clipboard, listener)
    }

    private fun stopWatchingForeignClips() {
        foreignClipWatch?.let { watch ->
            watch.clipboard.removePrimaryClipChangedListener(watch.listener)
        }
        foreignClipWatch = null
    }

    /**
     * True when the clipboard holds a clip copied by SubRosa, false when it holds something
     * else, null when it cannot be read: Android 10+ hides it from an application without
     * focus, and an empty clipboard has no description either.
     */
    private fun holdsOurClip(clipboard: ClipboardManager): Boolean? {
        val description = clipboard.primaryClipDescription ?: return null
        return description.label?.toString() == CLIP_LABEL
    }

    /**
     * Empties the clipboard unless it verifiably belongs to the user. When the clipboard
     * cannot be read (application in the background on Android 10+), it is emptied anyway:
     * leaving a secret behind is worse than emptying a clipboard the user filled meanwhile.
     */
    private fun clearClipboardUnlessForeign(clipboard: ClipboardManager) {
        if (holdsOurClip(clipboard) == false) {
            return
        }
        clearClipboard(clipboard)
    }

    /** Empties the clipboard. clearPrimaryClip exists from Android 9 (API 28). */
    private fun clearClipboard(clipboard: ClipboardManager) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            clipboard.clearPrimaryClip()
            return
        }
        clipboard.setPrimaryClip(ClipData.newPlainText("", ""))
    }
}
