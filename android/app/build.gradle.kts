import java.util.Base64

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// Flutter passes --dart-define entries to Gradle as base64-encoded strings.
// Non-release variants always use Google's sample app, even with live IDs.
val sampleAdMobApp = "ca-app-pub-3940256099942544~3347511713"
val releaseAdMobApp = providers.gradleProperty("dart-defines").orNull
    ?.split(',')?.asSequence()
    ?.map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
    ?.firstOrNull { it.startsWith("ADMOB_ANDROID_APP_ID=") }
    ?.substringAfter('=')?.takeIf { it.matches(Regex("ca-app-pub-[0-9]{16}~[0-9]{10}")) }

android {
    namespace = "com.example.smiley_toothy"
    compileSdk = 36
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11

        // ✅ ADD THIS
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.example.smiley_toothy"
        manifestPlaceholders["adMobAppId"] = sampleAdMobApp

        minSdk = flutter.minSdkVersion
        targetSdk = 36

        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            manifestPlaceholders["adMobAppId"] = releaseAdMobApp ?: sampleAdMobApp
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

// ✅ ADD THIS ENTIRE BLOCK
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
