# Emulator test rig

Real-device-like testing for the lock, overlays and the Reels counter, because unit tests can't see window behaviour.

1. One-time setup: `bash build/emu/setup.sh` (downloads cmdline-tools + Android 34 Google Play image, creates AVD `lf34`).
2. Boot: `emulator -avd lf34 -no-snapshot -no-audio -gpu swiftshader_indirect -no-window` (WHPX is available on this PC).
3. Build the stand-in Reels app (package `com.instagram.android`, vertical ViewPager2 + feed + comments list):
   `cd tools/testrig/fakeig && echo sdk.dir=C:/Users/nihal/AppData/Local/Android/Sdk > local.properties && ./gradlew.bat :app:assembleDebug`
   (JAVA_HOME = Android Studio's `jbr`).
4. Install LockFeed + the stand-in, enable the service:
   `adb shell settings put secure enabled_accessibility_services com.lockfeed.myapp/com.nihal.lockfeed.LockService`
5. Scenarios (expected counter change): 3 swipes with ~2.4 s dwell = +3; 4 rapid swipes = +1; Home tab feed scroll = 0;
   back to Reels tab = 0; comments list scroll = 0; Home / Recents -> pill gone; return from Recents -> same count.
   Set `LockService.DEBUG = true` and `adb logcat -s LockFeed` for detailed logs.
Real YouTube Shorts can't be loaded on the emulator (no sign-in), so only the stand-in covers counting.
