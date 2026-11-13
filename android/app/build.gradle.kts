import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

/*=================*/
/* RELEASE SIGNING */
/*=================*/
// The release key never lives in the repository: android/key.properties (ignored by git,
// see android/key.properties.example and docs/publication/SIGNATURE_ANDROID.md) names the
// keystore and its passwords. Without that file the release build is left unsigned, which
// is what F-Droid expects: it builds the application from the sources and signs the APK
// with its own key. An unsigned APK cannot be installed nor uploaded to Google Play.
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
val keystoreProperties = Properties().apply {
    if (hasReleaseKeystore) {
        keystorePropertiesFile.inputStream().use { load(it) }
    }
}

/** A value of key.properties, with a clear error when it is missing. */
fun releaseKeystoreProperty(name: String): String {
    return keystoreProperties.getProperty(name)?.takeIf { it.isNotBlank() }
        ?: throw GradleException(
            "android/key.properties must define '$name', see android/key.properties.example"
        )
}

if (!hasReleaseKeystore) {
    // Printed once, only when a release task is about to run
    gradle.taskGraph.whenReady {
        if (allTasks.any { task -> task.name.endsWith("Release") }) {
            logger.warn(
                "WARNING: android/key.properties not found, the release build is NOT signed. " +
                    "This is expected for an F-Droid build. For Google Play or a direct " +
                    "installation, create the file from android/key.properties.example."
            )
        }
    }
}

android {
    namespace = "fr.subrosa.app"
    compileSdk = flutter.compileSdkVersion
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
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                // A relative path is resolved from the android/ folder, like key.properties itself
                storeFile = rootProject.file(releaseKeystoreProperty("storeFile"))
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

            if (hasReleaseKeystore) {
                signingConfig = signingConfigs.getByName("release")
            }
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
