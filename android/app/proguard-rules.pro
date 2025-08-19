# Flutter core
-keep class io.flutter.** { *; }
-dontwarn io.flutter.**

# Keep Flutter plugins and embedding
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.embedding.**

# Gson (if using)
-keep class com.google.gson.** { *; }
-dontwarn com.google.gson.**

# Dio / OkHttp (if using)
-keep class okhttp3.** { *; }
-dontwarn okhttp3.**

# Retrofit (if using)
-keep class retrofit2.** { *; }
-dontwarn retrofit2.**

# Keep JSON-serializable models
-keep class com.example.bakers.models.** { *; }

# Retain annotations used by serializers
-keepattributes *Annotation*

# Flutter deferred components (fix your current build error)
-keep class com.google.android.play.** { *; }
-dontwarn com.google.android.play.**

-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**

-keep class com.google.android.play.core.splitinstall.** { *; }
-dontwarn com.google.android.play.core.splitinstall.**

-keep class com.google.android.play.core.tasks.** { *; }
-dontwarn com.google.android.play.core.tasks.**

-keep class io.flutter.embedding.engine.deferredcomponents.** { *; }
-dontwarn io.flutter.embedding.engine.deferredcomponents.**
