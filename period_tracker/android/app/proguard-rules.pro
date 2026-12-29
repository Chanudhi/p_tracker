# flutter_local_notifications stores scheduled notifications with Gson and
# reflection; R8 must not rename or strip these classes.
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class com.google.gson.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
