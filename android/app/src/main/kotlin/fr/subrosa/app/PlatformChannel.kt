package fr.subrosa.app

import android.app.Activity
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PersistableBundle
import android.view.WindowManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Native features exposed to Dart, see lib/data/services/security/platform_channel_service.dart:
 * the screen protection, the clipboard flag that hides copied secrets, and the removal of a
 * copied secret from the clipboard.
 *
 * The removal is scheduled here rather than in Dart: Android 10+ hides the clipboard from an
 * application without focus, so Dart cannot tell whether the clipboard still holds the secret,
 * and a Dart timer dies with the Flutter engine when the activity is destroyed. This object
 * outlives the activities, so the removal survives them as long as the process does.
 */
object PlatformChannel {
    private const val CHANNEL_NAME = "fr.subrosa.app/platform"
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

    /** Registers the method channel on the Flutter engine of an activity. */
    fun register(activity: Activity, flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
            .setMethodCallHandler { call, result ->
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
                        clearClipboardNow(clipboardManagerOf(activity))
                        result.success(null)
                    }
                    "scheduleClipboardClear" -> {
                        /* Dart sends an int, received as Integer or Long depending on its size */
                        val delayMs = call.argument<Number>("delayMs")?.toLong() ?: 0L
                        scheduleClipboardClear(clipboardManagerOf(activity), delayMs)
                        result.success(null)
                    }
                    "cancelClipboardClear" -> {
                        cancelClipboardClear()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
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
     * alive after it is destroyed, and the listener must be removed from the same instance it
     * was added to.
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
     */
    private fun scheduleClipboardClear(clipboard: ClipboardManager, delayMs: Long) {
        cancelClipboardClear()

        val clearRunnable = Runnable {
            pendingClipboardClear = null
            stopWatchingForeignClips()
            clearClipboardUnlessForeign(clipboard)
        }
        pendingClipboardClear = clearRunnable
        mainThreadHandler.postDelayed(clearRunnable, delayMs)

        watchForeignClips(clipboard)
    }

    /** Forgets the pending removal: the vault locks, or a value that is not secret is copied. */
    private fun cancelClipboardClear() {
        pendingClipboardClear?.let { mainThreadHandler.removeCallbacks(it) }
        pendingClipboardClear = null
        stopWatchingForeignClips()
    }

    /** Removes our clip at once, when the vault locks. The pending removal is no longer needed. */
    private fun clearClipboardNow(clipboard: ClipboardManager) {
        cancelClipboardClear()
        clearClipboardUnlessForeign(clipboard)
    }

    /**
     * Watches the clipboard after a copy. Android only tells the application that has the
     * focus (or the keyboard) that the clip changed: while SubRosa is in the foreground, a
     * clip copied elsewhere cancels the pending removal so that it is not wiped. In the
     * background the listener stays silent and the removal decides on its own, see
     * [clearClipboardUnlessForeign].
     */
    private fun watchForeignClips(clipboard: ClipboardManager) {
        val listener = ClipboardManager.OnPrimaryClipChangedListener {
            /* Our own copies trigger the listener too: only a foreign clip cancels the removal */
            if (holdsOurClip(clipboard) == false) {
                cancelClipboardClear()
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
