plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The key is outside of the repository: its properties are in
// ~/.gradle/gradle.properties, see README.md.
val uploadStoreFile = providers.gradleProperty("tasukamiStoreFile").orNull

android {
    namespace = "io.github.alimektor.tasukami"
    // Required by flutter_local_notifications. Flutter 3.50 has 36 by default.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Required by flutter_local_notifications.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // Must not be changed: it is the name in Google Play.
        applicationId = "io.github.alimektor.tasukami"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    packaging {
        jniLibs {
            // Libraries of tool/build_git_libraries.sh are used instead of the
            // ones in git2dart_binaries.
            pickFirsts += listOf("libgit2", "libssh2", "libssl", "libcrypto")
                .map { "**/$it.so" }
        }
    }

    signingConfigs {
        if (uploadStoreFile != null) {
            create("upload") {
                storeFile = file(uploadStoreFile)
                storePassword = providers.gradleProperty("tasukamiStorePassword").get()
                keyAlias = providers.gradleProperty("tasukamiKeyAlias").get()
                keyPassword = providers.gradleProperty("tasukamiKeyPassword").get()
            }
        }
    }

    buildTypes {
        release {
            // Without the key, the application can be built, but not published.
            signingConfig = signingConfigs.findByName("upload")
                ?: signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

flutter {
    source = "../.."
}
