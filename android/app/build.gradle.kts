import com.android.build.api.dsl.ApplicationExtension
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Read Flutter values before configuring the AGP typed DSL (AGP 9+).
val flutterCompileSdkVersion = flutter.compileSdkVersion
val flutterNdkVersion = flutter.ndkVersion
val flutterMinSdkVersion = flutter.minSdkVersion
val flutterTargetSdkVersion = flutter.targetSdkVersion
val flutterVersionCode = flutter.versionCode
val flutterVersionName = flutter.versionName

// Product identity and signing are deliberately supplied outside the repository.
// Never fall back to a debug key for a release artifact.
val releaseApplicationId = providers.gradleProperty("lullabay.applicationId").orNull
    ?: providers.environmentVariable("LULLABAY_APPLICATION_ID").orNull
val releaseStoreFile = providers.environmentVariable("LULLABAY_RELEASE_STORE_FILE").orNull
val releaseStorePassword = providers.environmentVariable("LULLABAY_RELEASE_STORE_PASSWORD").orNull
val releaseKeyAlias = providers.environmentVariable("LULLABAY_RELEASE_KEY_ALIAS").orNull
val releaseKeyPassword = providers.environmentVariable("LULLABAY_RELEASE_KEY_PASSWORD").orNull
val hasReleaseSigning = listOf(
    releaseStoreFile,
    releaseStorePassword,
    releaseKeyAlias,
    releaseKeyPassword,
).all { !it.isNullOrBlank() }
val releaseTaskRequested = gradle.startParameter.taskNames.any {
    it.contains("release", ignoreCase = true)
}

if (releaseTaskRequested) {
    if (releaseApplicationId.isNullOrBlank() ||
        releaseApplicationId.startsWith("com.example.")
    ) {
        throw GradleException(
            "Set -Plullabay.applicationId or LULLABAY_APPLICATION_ID to the " +
                "app's permanent, non-example package ID before building release.",
        )
    }
    if (!hasReleaseSigning) {
        throw GradleException(
            "Set LULLABAY_RELEASE_STORE_FILE, LULLABAY_RELEASE_STORE_PASSWORD, " +
                "LULLABAY_RELEASE_KEY_ALIAS and LULLABAY_RELEASE_KEY_PASSWORD " +
                "to sign a release build.",
        )
    }
}

extensions.configure<ApplicationExtension> {
    namespace = "com.example.lullabay"
    compileSdk = flutterCompileSdkVersion
    ndkVersion = flutterNdkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Debug remains runnable without product credentials. Release tasks above
        // explicitly reject this example identifier.
        applicationId = releaseApplicationId ?: "com.example.lullabay"
        minSdk = flutterMinSdkVersion
        targetSdk = flutterTargetSdkVersion
        versionCode = flutterVersionCode
        versionName = flutterVersionName
    }

    if (hasReleaseSigning) {
        signingConfigs.create("release") {
            storeFile = file(releaseStoreFile!!)
            storePassword = releaseStorePassword
            keyAlias = releaseKeyAlias
            keyPassword = releaseKeyPassword
        }
    }

    buildTypes {
        getByName("release") {
            if (hasReleaseSigning) {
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
