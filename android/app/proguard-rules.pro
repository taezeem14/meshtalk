# MeshTalk ProGuard / R8 release rules

# Keep MeshTalk native Kotlin bridge, foreground service, boot receiver & Flutter channels
-keep class dev.taezeem14.meshtalk.** { *; }
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep Google Play Services Nearby Connections callbacks
-keep class com.google.android.gms.nearby.** { *; }
-dontwarn com.google.android.gms.nearby.**

# Keep flutter_local_notifications & GSON/JSON models used for scheduled/pending notifications
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-dontwarn com.dexterous.flutterlocalnotifications.**

# Keep local_auth & AndroidX BiometricPrompt callbacks
-keep class androidx.biometric.** { *; }
-dontwarn androidx.biometric.**

# Keep flutter_secure_storage & Tink crypto providers for Android Keystore wrapping
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class androidx.security.crypto.** { *; }
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.crypto.tink.**

# Keep mobile_scanner / CameraX / ML Kit barcode classes
-keep class dev.steenbakker.mobile_scanner.** { *; }
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**
-dontwarn androidx.camera.**

# Suppress unused optional Play Store deferred component classes referenced by Flutter embedding
-dontwarn com.google.android.play.core.**

# Suppress benign optional annotation warnings in R8
-dontwarn org.codehaus.mojo.animal_sniffer.IgnoreJRERequirement
-dontwarn javax.annotation.**
-dontwarn com.google.errorprone.annotations.**

# Strip verbose debug logs in release builds
-assumenosideeffects class android.util.Log {
    public static int v(...);
    public static int d(...);
}
