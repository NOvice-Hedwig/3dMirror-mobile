import java.net.URI
import java.util.Base64

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.mirror_3d"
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
        applicationId = "com.example.mirror_3d"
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

flutter {
    source = "../.."
}

// Release builds must point at an https API:
//   flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com
// Flutter passes the defines as the `dart-defines` property: comma-separated, each one
// base64-encoded "NAME=value". Same rule as releaseApiProblem() in
// lib/core/config/api_config.dart. Read here, at configuration time, so the task itself
// doesn't touch `project`.
val releaseApiBaseUrl: String? =
    (project.findProperty("dart-defines") as String?)
        ?.split(",")
        ?.filter { it.isNotBlank() }
        ?.map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
        ?.firstOrNull { it.startsWith("API_BASE_URL=") }
        ?.removePrefix("API_BASE_URL=")

tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    val url = releaseApiBaseUrl
    doFirst {
        val uri = url?.let { runCatching { URI(it) }.getOrNull() }
        if (uri == null || !uri.scheme.equals("https", ignoreCase = true) || uri.host.isNullOrEmpty()) {
            throw GradleException(
                "Release builds need --dart-define=API_BASE_URL=https://<host> " +
                    "(got ${url?.let { "\"$it\"" } ?: "none"})")
        }
    }
}
