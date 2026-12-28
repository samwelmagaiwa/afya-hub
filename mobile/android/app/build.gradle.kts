plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "tz.healthcare.afya_hub"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "tz.healthcare.afya_hub"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // The scheme AppAuth listens on for the sign-in redirect. It must match the scheme of OAUTH_REDIRECT_URL
        // (default `tz.healthcare.afyahub:/oauth2redirect`) and a redirect URI registered on the Keycloak client.
        manifestPlaceholders["appAuthRedirectScheme"] =
            (project.findProperty("oauthRedirectScheme") as String?) ?: "tz.healthcare.afyahub"
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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

// Screen sharing is never used in a video visit: leave the SDK's module for it, and what it declares, out of the app.
configurations.all {
    exclude(group = "io.agora.rtc", module = "full-screen-sharing")
}
