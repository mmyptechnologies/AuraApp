# Keep Flutter embedding, SoLoud native JNI, audio_service, and Health Connect classes intact
-keep class com.aura.mindbodybalance.** { *; }
-keep class com.ryanheise.audioservice.** { *; }
-keep class es.antonborri.home_widget.** { *; }
-keep class androidx.health.connect.client.** { *; }
-dontwarn com.google.errorprone.annotations.**
