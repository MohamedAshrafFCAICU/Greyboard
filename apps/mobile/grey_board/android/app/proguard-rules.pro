# Greyboard Release R8 / ProGuard Keep Rules

# Keep app entry & package classes under R8 full mode
-keep class com.fcai.greyboard.** { *; }

# Keep Flutter wrapper & engine classes under R8 full mode
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep Gson / serialization classes used by plugins
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.** { *; }

# Keep flutter_secure_storage classes
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# Keep mobile_scanner, ML Kit barcode scanning, Barhopper & CameraX classes
-keep class dev.steenbakker.mobile_scanner.** { *; }
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.libraries.barhopper.** { *; }
-keep class androidx.camera.** { *; }
-keep class io.flutter.plugins.camerax.** { *; }

# Suppress missing Play Core classes referenced optionally by Flutter deferred components
-dontwarn com.google.android.play.core.**

# Release safety-net keep rules (webview, FCM, Google Sign-In, Credentials)
-keep class io.flutter.plugins.webviewflutter.** { *; }
-keep class io.flutter.plugins.firebase.messaging.** { *; }
-keep class com.google.firebase.messaging.** { *; }
-keep class io.flutter.plugins.googlesignin.** { *; }
-keep class androidx.credentials.** { *; }
-keep class com.google.android.libraries.identity.googleid.** { *; }
-keepattributes *Annotation*, Signature, InnerClasses
