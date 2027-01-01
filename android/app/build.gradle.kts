import java.util.Base64
import java.util.Properties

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

val uploadProperties = Properties()
val uploadFile = rootProject.file("key.properties")
if (uploadFile.isFile) {
    uploadFile.inputStream().use { uploadProperties.load(it) }
}

android {
    namespace = "com.chamuditha.smileytoothy"
    compileSdk = 36
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11

        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.chamuditha.smileytoothy"
        manifestPlaceholders["adMobAppId"] = sampleAdMobApp

        minSdk = flutter.minSdkVersion
        targetSdk = 36

        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            storeFile = uploadProperties.getProperty("storeFile")?.let { rootProject.file(it) }
            storePassword = uploadProperties.getProperty("storePassword")
            keyAlias = uploadProperties.getProperty("keyAlias")
            keyPassword = uploadProperties.getProperty("keyPassword")
        }
    }

    buildTypes {
        release {
            manifestPlaceholders["adMobAppId"] = releaseAdMobApp ?: sampleAdMobApp
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

// Allow debug builds without local credentials, but never publish unsigned output.
val hasUploadKey = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    .all { !uploadProperties.getProperty(it).isNullOrBlank() }
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    doFirst {
        check(hasUploadKey) { "Restore android/key.properties and your upload keystore for release builds." }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
