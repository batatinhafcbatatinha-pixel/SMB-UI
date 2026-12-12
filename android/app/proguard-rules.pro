# Suppress warnings about optional classes referenced by smb/mbassador libraries
-dontwarn javax.el.**
-dontwarn org.ietf.jgss.**
-dontwarn net.engio.mbassy.**
-dontwarn com.hierynomus.**

# Keep the main classes so they don't get removed if used reflectively
-keep class net.engio.mbassy.** { *; }
-keep class com.hierynomus.** { *; }
-keep class org.videolan.libvlc.** { *; }

# Keep SLF4J bindings if present
-dontwarn org.slf4j.**

# If you still see missing classes listed in build output, add them to -dontwarn
# or include the required library on the classpath if you need that functionality.

# dcerpc (share list): its classes are found by name; Guava refers to optional annotations.
-keep class com.rapid7.client.dcerpc.** { *; }
-dontwarn com.rapid7.client.dcerpc.**
-dontwarn com.google.errorprone.annotations.**
-dontwarn com.google.j2objc.annotations.**
-dontwarn org.checkerframework.**
-dontwarn javax.annotation.**
-dontwarn sun.misc.Unsafe
