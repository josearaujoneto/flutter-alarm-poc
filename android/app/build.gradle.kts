plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "br.com.joseneto.alarm_poc"
    // Fixado em 37 (e nao flutter.compileSdkVersion, que e 36) porque
    // flutter_local_notifications, permission_handler_android e
    // androidx.core 1.19.0 exigem compilacao contra a API 37 ou maior.
    // Isto NAO altera o comportamento do app em execucao: quem faz isso
    // e o targetSdk, logo abaixo.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Exigido por flutter_local_notifications: ela usa APIs de data e
        // hora do Java 8+ que precisam ser traduzidas para funcionar nas
        // versoes de Android cobertas pelo nosso minSdk 24.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "br.com.joseneto.alarm_poc"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        // Mantido no padrao do Flutter (36). NAO baixar: e o targetSdk
        // que faz o Android 14+ negar o alarme exato por padrao, e essa
        // friccao e exatamente o que esta prova de conceito mede.
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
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

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Versao recomendada pelo README do flutter_local_notifications 23.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
