import java.util.Properties
import java.io.FileInputStream

// ============================================================
// Lucky Spark — Android app module
// ============================================================
// Application identity is derived from lib/cfg/spark_hub.dart. Any
// rename here MUST also update:
//   • lib/cfg/spark_hub.dart              — LsHub.packageId / marketId
//   • lib/cfg/legal_links.dart            — public URLs
//   • android/app/src/main/kotlin/**/     — folder path + package line
//   • android/app/google-services.json    — package_name
//   • AndroidManifest.xml                 — android:label
// ============================================================

val keyPropertiesFile = rootProject.file("key.properties")
val keyProperties = Properties()
val hasKeystore = keyPropertiesFile.exists()
if (hasKeystore) {
    keyProperties.load(FileInputStream(keyPropertiesFile))
}

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// Apply the Google Services plugin only when google-services.json is
// really committed; the app must still compile without Firebase creds
// (offline / native path activates automatically).
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

android {
    namespace = "com.luckyspark.luckysparkgame"

    // TZ §"API levels": compileSdk 36 to satisfy plugin transitive deps,
    // targetSdk 35 for the Play Console requirement, minSdk 26 to reach
    // Android 8.0 devices (largest install base compatible with the
    // Firebase + AppsFlyer + local-notifications SDK matrix in use here).
    compileSdk = 36
    ndkVersion = "28.2.13676358"

    compileOptions {
        // flutter_local_notifications 19+ pulls java.time.* which requires
        // core-library desugaring on API < 26 targets. We ship minSdk 26
        // but keep desugaring on so any transitive dep that predicates on
        // it (e.g. some Firebase modules) resolves cleanly.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.luckyspark.luckysparkgame"
        minSdk = 26
        targetSdk = 35
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (hasKeystore) {
                keyAlias = keyProperties["keyAlias"] as String
                keyPassword = keyProperties["keyPassword"] as String
                storeFile = keyProperties["storeFile"]?.let { rootProject.file(it) }
                storePassword = keyProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            signingConfig = if (hasKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }

    packaging {
        resources {
            excludes += setOf(
                "META-INF/*.kotlin_module",
                "META-INF/AL2.0",
                "META-INF/LGPL2.1",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
