package fr.subrosa.app

/**
 * Activity opened by the Android autofill service, to choose or save an account.
 * It runs the Dart entry point `autofillEntryPoint` of lib/main.dart, which starts the
 * application in autofill mode. Declared with exported="false" in the manifest, so that
 * no other application can forge a request.
 */
class AutofillActivity : SubRosaFlutterActivity() {
    override fun getDartEntrypointFunctionName(): String {
        return "autofillEntryPoint"
    }
}
