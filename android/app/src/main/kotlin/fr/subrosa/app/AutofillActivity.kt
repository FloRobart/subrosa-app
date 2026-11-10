package fr.subrosa.app

import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Activity opened by the Android autofill service, to choose or save an account.
 * It runs the Dart entry point `autofillEntryPoint` of lib/main.dart, which starts the
 * application in autofill mode. Declared with exported="false" in the manifest, so that
 * no other application can forge a request.
 */
class AutofillActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        PlatformChannel.applySavedScreenProtection(this)
    }

    override fun getDartEntrypointFunctionName(): String {
        return "autofillEntryPoint"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PlatformChannel.register(this, flutterEngine)
    }
}
