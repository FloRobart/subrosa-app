package fr.subrosa.app

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivityLaunchConfigs.BackgroundMode
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Activity shared by the windows of SubRosa: the application and the autofill window.
 * FlutterFragmentActivity is required by the local_auth plugin.
 *
 * MainActivity is exported, as the launcher of the application: any other application can
 * start it with an intent of its choice. Flutter would read that intent to choose the first
 * screen (the data of a deep link, or the "route" extra), its background or a cached engine:
 * another application could then open an inner screen, such as the account choice of the
 * autofill, or crash the activity with an unknown value. Everything of the intent is ignored
 * here, so that SubRosa always starts on its own first screen.
 */
abstract class SubRosaFlutterActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        PlatformChannel.applySavedScreenProtection(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PlatformChannel.register(this, flutterEngine)
        BiometricKeyChannel.register(this, flutterEngine)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        PlatformChannel.unregister(flutterEngine)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    /* Neither the data of the intent, at launch or later, nor its "route" extra choose a screen */
    override fun shouldHandleDeeplinking(): Boolean = false

    override fun getInitialRoute(): String = FIRST_ROUTE

    /* An unknown "background_mode" extra would crash the activity */
    override fun getBackgroundMode(): BackgroundMode = BackgroundMode.opaque

    /* An unknown cached engine would crash the activity too: SubRosa never caches one */
    override fun getCachedEngineId(): String? = null

    override fun getCachedEngineGroupId(): String? = null

    private companion object {
        /** The router of the application starts from here on its own first screen. */
        const val FIRST_ROUTE = "/"
    }
}
