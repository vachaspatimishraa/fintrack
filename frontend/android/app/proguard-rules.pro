# Keep Isar native bindings
-keep class io.isar.** { *; }
-keep class dev.isar.** { *; }
-dontwarn io.isar.**
-dontwarn dev.isar.**

# Keep Google Sign-In, Credential Manager, & Google Identity
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**
-keep class androidx.credentials.** { *; }
-dontwarn androidx.credentials.**
-keep class com.google.android.libraries.identity.googleid.** { *; }
-dontwarn com.google.android.libraries.identity.googleid.**
-keep class io.flutter.plugins.googlesignin.** { *; }

# Keep AndroidX Biometric
-keep class androidx.biometric.** { *; }
