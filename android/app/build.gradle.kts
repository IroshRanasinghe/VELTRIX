plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.iroshana.veltrix"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.iroshana.veltrix"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

// The supplied car images in assets/cars/ are for development and the
// mockups only (spec 6.6): release and profile APKs and app bundles leave them out
// (assets/flutter_assets/assets/cars/**). The app then falls back to the
// code-drawn car. AGP's packaging excludes don't reach Android assets, so the
// files are dropped where Flutter copies its assets into the release build.
tasks.withType<Copy>().configureEach {
    if (name == "copyFlutterAssetsRelease" || name == "copyFlutterAssetsProfile") {
        eachFile {
            if (path.contains("flutter_assets/assets/cars/")) exclude()
        }
    }
}

flutter {
    source = "../.."
}
