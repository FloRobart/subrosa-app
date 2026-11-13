# R8 rules of the release build (isMinifyEnabled = true in build.gradle.kts).
#
# Flutter adds its own rules for the engine (io.flutter.**) and keeps every FlutterPlugin
# implementation. The plugins that reach classes by name (JNI bindings of package:jni,
# Moshi adapters of the autofill service) ship their consumer rules too. The rules below are
# deliberately conservative: they keep what the application cannot afford to lose, at the
# price of a slightly bigger APK. Remove a rule only after a release build has been tested
# on a device, biometric unlock, autofill and file picker included.

# Own native code: the activities are referenced by the manifest, the platform channel by
# the activities. Kept whole so that a future reflective use cannot break silently.
-keep class fr.subrosa.app.** { *; }

# Autofill service (flutter_autofill_service): the service is started by Android from the
# manifest, its data classes are serialised with Moshi code generation and looked up by name.
-keep class com.keevault.flutter_autofill_service.** { *; }
-keep class com.squareup.moshi.** { *; }
-keep @com.squareup.moshi.JsonClass class * { *; }
-keepclassmembers class * {
    @com.squareup.moshi.FromJson <methods>;
    @com.squareup.moshi.ToJson <methods>;
}
# Logging of the autofill plugin (tinylog providers are discovered through ServiceLoader)
-keep class org.tinylog.** { *; }
-dontwarn org.tinylog.**
-dontwarn io.github.oshai.**

# Secure storage (flutter_secure_storage): Tink encrypts the values, its optional
# dependencies are not on the classpath of an Android application.
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.errorprone.annotations.**
-dontwarn javax.annotation.**
-dontwarn com.google.api.client.**
-dontwarn org.joda.time.**

# Biometrics (local_auth) go through androidx.biometric, reached from Kotlin only.
-keep class androidx.biometric.** { *; }

# Kotlin classes that package:jni (path_provider, shared_preferences) looks up by name.
# Same list as the consumer rules of package:jni, repeated here in case a plugin drops them.
-keep class kotlin.Unit { *; }
-keep class kotlin.Result { *; }
-keep class kotlin.Result$Failure { *; }
-keep class kotlin.coroutines.Continuation { *; }
-keep class kotlin.coroutines.intrinsics.CoroutineSingletons { *; }
-keep class kotlin.coroutines.intrinsics.IntrinsicsKt { *; }
