#!/bin/bash
# 使用与发行应用相同的长期证书构建单独的设备测试 APK。
set -eu
cd "$(dirname "$0")/.."
export PATH="$ANDROID_HOME/build-tools/36.0.0:$PATH"
classes=build/app/intermediates/javac/release/compileReleaseJavaWithJavac/classes
api="$ANDROID_HOME/platforms/android-36/android.jar"
out=build/smoke
mkdir -p "$out"/{java,dex}
javac --release 11 -encoding UTF-8 -cp "$api:$classes" -d "$out/java" test/android/*.java
d8 --min-api 26 --lib "$api" --classpath "$classes" --output "$out/dex" "$out"/java/app/miaomiaoling/alarm/*.class
aapt2 link -I "$api" --manifest test/android/AndroidManifest.xml --min-sdk-version 26 --target-sdk-version 36 -o "$out/plain.apk"
zip -qj "$out/plain.apk" "$out/dex/classes.dex"
zipalign -f 4 "$out/plain.apk" "$out/aligned.apk"
prop() { sed -n "s/^$1=//p" android/key.properties; }
test -s android/key.properties || { echo "缺少发行签名配置"; exit 1; }
export MEOW_STORE_PASSWORD="$(prop storePassword)" MEOW_KEY_PASSWORD="$(prop keyPassword)"
apksigner sign --ks "$(prop storeFile)" --ks-pass env:MEOW_STORE_PASSWORD --key-pass env:MEOW_KEY_PASSWORD --ks-key-alias "$(prop keyAlias)" --out "$out/smoke.apk" "$out/aligned.apk"
unset MEOW_STORE_PASSWORD MEOW_KEY_PASSWORD
