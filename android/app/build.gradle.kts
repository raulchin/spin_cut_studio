import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val signingPropertiesFile = providers.environmentVariable("SPINCUT_SIGNING_PROPERTIES")
    .map { rootProject.file(it) }
    .getOrElse(rootProject.file("key.properties"))
val releaseSigning = Properties().apply {
    if (signingPropertiesFile.isFile) {
        signingPropertiesFile.inputStream().use { load(it) }
    }
}
val missingSigningFields = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    .filter { releaseSigning.getProperty(it).isNullOrBlank() }
val releaseKeystore = releaseSigning.getProperty("storeFile")?.takeIf { it.isNotBlank() }
    ?.let { signingPropertiesFile.parentFile.resolve(it) }
val releaseSigningError = when {
    missingSigningFields.isNotEmpty() ->
        "Configura la firma Android en key.properties o SPINCUT_SIGNING_PROPERTIES. Faltan: ${missingSigningFields.joinToString()}."
    releaseKeystore?.isFile != true -> "El almacén de claves de publicación no existe."
    else -> null
}

android {
    namespace = "com.chinlabsgroup.spin_cut_studio"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.chinlabsgroup.spin_cut_studio"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseSigningError == null) {
            create("release") {
                storeFile = releaseKeystore
                storePassword = releaseSigning.getProperty("storePassword")
                keyAlias = releaseSigning.getProperty("keyAlias")
                keyPassword = releaseSigning.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
        }
    }
}

val checkReleaseSigning = tasks.register("checkReleaseSigning") {
    doLast {
        check(releaseSigningError == null) { releaseSigningError.orEmpty() }
    }
}
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    dependsOn(checkReleaseSigning)
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
