#!/bin/bash
# 使用与内测应用相同的本地调试证书构建单独的设备测试 APK。
set -eu
cd "$(dirname "$0")/.."
export PATH="$ANDROID_HOME/build-tools/36.0.0:$PATH"
classes=build/app/intermediates/javac/release/compileReleaseJavaWithJavac/classes
api="$ANDROID_HOME/platforms/android-36/android.jar"
out=build/smoke
mkdir -p "$out"/{java,dex}
javac --release 11 -encoding UTF-8 -cp "$api:$classes" -d "$out/java" test/android/AlarmSmoke.java
d8 --min-api 26 --lib "$api" --classpath "$classes" --output "$out/dex" "$out"/java/app/miaomiaoling/alarm/*.class
aapt2 link -I "$api" --manifest test/android/AndroidManifest.xml --min-sdk-version 26 --target-sdk-version 36 -o "$out/plain.apk"
zip -qj "$out/plain.apk" "$out/dex/classes.dex"
zipalign -f 4 "$out/plain.apk" "$out/aligned.apk"
key="${ANDROID_USER_HOME:-$HOME/.android}/debug.keystore"
apksigner sign --ks "$key" --ks-pass pass:android --ks-key-alias androiddebugkey --out "$out/smoke.apk" "$out/aligned.apk"
