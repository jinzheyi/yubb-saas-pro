# Flutter / R8 混淆保护规则
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }
-dontwarn io.flutter.embedding.**

# WebRTC / LiveKit
-keep class org.webrtc.** { *; }
-dontwarn org.webrtc.**

# CallKit / Notifications / Firebase
-keep class com.hiennv.flutter_callkit_incoming.** { *; }
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class com.google.firebase.** { *; }
-dontwarn com.google.errorprone.annotations.**
-dontwarn javax.annotation.**

# MLKit Barcode
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**
