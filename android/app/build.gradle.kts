import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing is configured outside the repository.
// Default: ~/keys/mero_audio_player/key.properties
// Override: MERO_SIGNING_PROPERTIES=/absolute/path/to/key.properties
val signingPropertiesFile = System.getenv("MERO_SIGNING_PROPERTIES")?.let { file(it) }
    ?: file("${System.getProperty("user.home")}/keys/mero_audio_player/key.properties")
val keystoreProperties = Properties()
val hasReleaseKeystore = signingPropertiesFile.exists()
if (hasReleaseKeystore) {
    FileInputStream(signingPropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "com.sleman.mero_audio_player"
    compileSdk = flutter.compileSdkVersion
    // Kept in sync with the Flutter SDK default (and with mero_focus) so the app
    // and every plugin build against the same NDK, avoiding version mismatch
    // warnings and duplicated native builds.
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.sleman.mero_audio_player"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        getByName("release") {
            isMinifyEnabled = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                null
            }
        }
        getByName("debug") {
            isMinifyEnabled = false
        }
    }
}

gradle.taskGraph.whenReady {
    val releaseRequested = allTasks.any { it.name.contains("Release", ignoreCase = true) }
    if (releaseRequested && !hasReleaseKeystore) {
        throw GradleException(
            "Release signing is not configured. Create " +
                "${System.getProperty("user.home")}/keys/mero_audio_player/key.properties " +
                "or set MERO_SIGNING_PROPERTIES."
        )
    }
}

flutter {
    source = "../.."
}
