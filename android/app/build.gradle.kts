import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

/*=================*/
/* RELEASE SIGNING */
/*=================*/
// Release signing key, described by android/key.properties: never committed (see
// android/.gitignore, android/key.properties.example and docs/publication/SIGNATURE_ANDROID.md).
// The CI writes this file from the secrets of the repository, just before the build, with the
// keystore next to this file (android/app/release-keystore.jks).
//
// Without it, a release build is signed with the debug key, so that `flutter build apk --release`
// works on any machine. That is how F-Droid rebuilds the application: it then checks that its
// build and the APK of the GitHub Release are identical, the signature apart, and publishes the
// latter. A debug-signed APK installs on a phone, but neither Google Play nor F-Droid accept it.
val releaseKeystorePropertiesFile = rootProject.file("key.properties")
val releaseKeystoreProperties = Properties()

if (releaseKeystorePropertiesFile.exists()) {
    releaseKeystorePropertiesFile.inputStream().use { releaseKeystoreProperties.load(it) }
}

/** A value of key.properties, with a clear error when it is missing. */
fun releaseKeystoreProperty(name: String): String {
    return releaseKeystoreProperties.getProperty(name)?.takeIf { it.isNotBlank() }
        ?: throw GradleException(
            "android/key.properties must define '$name', see android/key.properties.example"
        )
}

if (!releaseKeystorePropertiesFile.exists()) {
    // Printed once, only when a release task is about to run
    gradle.taskGraph.whenReady {
        if (allTasks.any { task -> task.name.endsWith("Release") }) {
            logger.warn(
                "WARNING: android/key.properties not found, the release build is signed with " +
                    "the DEBUG key. This is expected for an F-Droid build or a local test. " +
                    "To sign with the release key, see android/key.properties.example."
            )
        }
    }
}

android {
    namespace = "fr.subrosa.app"
    // Android 17 (API 37) instead of the Flutter default (36): the autofill plugin
    // (flutter_autofill_service) is compiled against API 37, and an app must compile against at
    // least the API of its plugins. Only the APIs available at compile time change: the runtime
    // behaviour still follows targetSdk, and the supported devices still follow minSdk.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "fr.subrosa.app"
        // Android 10 (API 29) at least: required by the autofill plugin (flutter_autofill_service)
        minSdk = 29
        targetSdk = flutter.targetSdkVersion
        // From the "version: X.Y.Z+N" line of pubspec.yaml, written by the CI at each release
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // The Android Gradle plugin adds to the APK the list of its dependencies, encrypted for
    // Google only: F-Droid refuses this unreadable block. The App Bundle keeps it, as it only
    // goes to Google Play.
    dependenciesInfo {
        includeInApk = false
    }

    signingConfigs {
        if (releaseKeystorePropertiesFile.exists()) {
            create("release") {
                // A relative path is resolved from the android/app/ folder, where the CI
                // writes the keystore (storeFile=release-keystore.jks)
                storeFile = file(releaseKeystoreProperty("storeFile"))
                storePassword = releaseKeystoreProperty("storePassword")
                keyAlias = releaseKeystoreProperty("keyAlias")
                keyPassword = releaseKeystoreProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Unused code and resources are removed, the rest is obfuscated: smaller APK.
            // The classes that the plugins reach by name are kept by proguard-rules.pro
            // (and by res/raw/keep.xml for the drawable of the autofill service).
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )

            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
