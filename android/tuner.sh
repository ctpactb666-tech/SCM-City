#!/usr/bin/env bash
# Add the Java bridge to an isolated copy of the Godot template before export and signing.
set -euo pipefail
tools=$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)
api=$(ls "$ANDROID_HOME"/platforms/android-*/android.jar | grep -E '/android-[0-9]+/' | sort -V | tail -1)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/obj" "$tmp/dex"
javac --release 8 -classpath "$api" -d "$tmp/obj" android/CityTuner.java
"$tools/d8" --min-api 24 --lib "$api" --output "$tmp/dex" "$tmp"/obj/com/amen/scmcity/*.class
python3 - "$1" "$tmp/dex/classes.dex" <<'PY'
import sys,zipfile
with zipfile.ZipFile(sys.argv[1],"a") as z:
    i=2
    while f"classes{i}.dex" in z.namelist():
        i+=1
    z.write(sys.argv[2],f"classes{i}.dex")
PY
