import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // Plugin google-services sengaja tidak dipasang dulu.
    // google-services.json lama hanya berisi package com.example.pmp_003, jadi build
    // dengan applicationId baru akan gagal. Firebase tetap jalan karena main.dart memakai
    // DefaultFirebaseOptions dari firebase_options.dart. Setelah aplikasi Android baru
    // didaftarkan dan `flutterfire configure` dijalankan, plugin ini akan dipasang lagi
    // otomatis oleh FlutterFire (lihat FIREBASE_SETUP.md).
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Signing release (Materi P11): password dibaca dari android/key.properties yang tidak di-commit.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
// Kunci release hanya dipakai jika key.properties ADA dan file .jks yang ditunjuknya juga ada.
val hasReleaseKeystore = keystorePropertiesFile.exists() &&
    (keystoreProperties["storeFile"] as String?)?.let { file(it).exists() } == true

android {
    namespace = "com.teamsarh.jurnalabsensi"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // ID unik kelompok Team SAR+H. Harus sama dengan namespace dan package MainActivity.kt.
        applicationId = "com.teamsarh.jurnalabsensi"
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

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = keystoreProperties["storeFile"]?.let { file(it as String) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
        release {
            // Tanpa keystore (misalnya di laptop anggota lain) build release
            // jatuh ke debug key supaya `flutter build apk --release` tetap berhasil.
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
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
