#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/app"
OUT="$ROOT/build"
SDK="${ANDROID_HOME:-/opt/android-sdk}"
AJAR="$SDK/platforms/android-35/android.jar"
RESJAR="$SDK/platforms/android-28/android.jar"
AAPT2="${AAPT2:-aapt2}"
R8JAR="$SDK/build-tools/35.0.0/lib/d8.jar"
ZIPALIGN="${ZIPALIGN:-zipalign}"
APKSIGNER="${APKSIGNER:-apksigner}"
KEYSTORE="${KEYSTORE:?set KEYSTORE to your signing keystore}"
KS_PASS="${KS_PASS:?set KS_PASS}"
KS_ALIAS="${KS_ALIAS:-partitionstudio}"
OUTPUT="${OUTPUT:-$OUT/Dozjlc-tool.apk}"
rm -rf "$OUT" && mkdir -p "$OUT/gen" "$OUT/classes" "$OUT/r8" "$OUT/assets"
"$AAPT2" compile --dir "$APP/res" -o "$OUT/res.zip"
"$AAPT2" link -o "$OUT/app-unsigned.apk" -I "$RESJAR" \
  --manifest "$APP/AndroidManifest.xml" --java "$OUT/gen" \
  --min-sdk-version 26 --target-sdk-version 34 --auto-add-overlay "$OUT/res.zip"
find "$APP/src" "$OUT/gen" -name '*.java' -print > "$OUT/sources.txt"
javac -encoding UTF-8 -source 8 -target 8 -Xlint:-options \
  -bootclasspath "$AJAR:$SDK/build-tools/35.0.0/core-lambda-stubs.jar" -classpath "$AJAR" \
  -d "$OUT/classes" @"$OUT/sources.txt"
find "$OUT/classes" -name '*.class' -print > "$OUT/classes.txt"
java -cp "$R8JAR" com.android.tools.r8.R8 --release --min-api 26 --lib "$AJAR" \
  --output "$OUT/r8" --pg-conf "$ROOT/proguard-rules.pro" @"$OUT/classes.txt"
test -f "$OUT/r8/classes.dex"
(cd "$OUT/r8" && zip -q -9 "$OUT/app-unsigned.apk" classes.dex)
"$ZIPALIGN" -f 4 "$OUT/app-unsigned.apk" "$OUT/app-aligned.apk"
"$APKSIGNER" sign --ks "$KEYSTORE" --ks-key-alias "$KS_ALIAS" \
  --ks-pass "pass:$KS_PASS" --key-pass "pass:$KS_PASS" \
  --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true \
  --out "$OUTPUT" "$OUT/app-aligned.apk"
"$APKSIGNER" verify "$OUTPUT"
ls -lh "$OUTPUT"
