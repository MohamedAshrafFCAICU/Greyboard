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

# Suppress missing Play Core classes referenced optionally by Flutter deferred components
-dontwarn com.google.android.play.core.**
