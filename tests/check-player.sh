#!/usr/bin/env bash
set -euo pipefail
tools=$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)
api=$(ls "$ANDROID_HOME"/platforms/android-*/android.jar | grep -E '/android-[0-9]+/' | sort -V | tail -1)
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
mkdir "$dir/obj"
javac --release 8 -classpath "$api" -d "$dir/obj" android/CityTuner.java tests/RadioCheck.java
cd "$dir"
cat >AndroidManifest.xml <<'XML'
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="com.amen.tunertest">
 <uses-sdk android:minSdkVersion="24" android:targetSdkVersion="35"/>
 <instrumentation android:name=".RadioCheck" android:targetPackage="com.amen.scmcity"/>
 <application android:hasCode="true"/>
</manifest>
XML
"$tools/d8" --min-api 24 --lib "$api" --classpath obj --output . obj/com/amen/tunertest/RadioCheck.class
"$tools/aapt" package -M AndroidManifest.xml -I "$api" -F check.apk
zip -q check.apk classes.dex
"$tools/apksigner" sign --ks "$HOME/.android/debug.keystore" --ks-pass pass:android check.apk
adb install check.apk
adb shell am instrument -w com.amen.tunertest/.RadioCheck | tee check.txt
grep PLAYER_OK check.txt
