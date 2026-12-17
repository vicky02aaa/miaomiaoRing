#!/usr/bin/env bash
# 校验最终发行包及对应 Git 源码，任一条件不满足即停止。
set -euo pipefail
cd "$(dirname "$0")/.."
apk=${1:-build/app/outputs/flutter-apk/app-release.apk}
export PATH="$ANDROID_HOME/build-tools/36.0.0:$PATH"
v=$(awk '/^version:/{print $2}' pubspec.yaml)
cert=b34771b0dcb0fb6516fc4ac81beeef65fbe1a85a4d881f3a844e3642549c4042
apksigner verify --print-certs "$apk" | grep -F "certificate SHA-256 digest: $cert"
aapt dump badging "$apk" | grep -F "package: name='app.miaomiaoling.alarm.stable' versionCode='${v#*+}' versionName='${v%+*}'"
permissions=$(aapt dump permissions "$apk")
if grep -q 'android.permission.INTERNET' <<< "$permissions"; then echo '不允许联网权限'; exit 1; fi
zipalign -c -P 16 4 "$apk"
python3 - "$apk" <<'PY'
import sys,zipfile,pathlib,subprocess
bad=('.p12','.pfx','.pem','.jks','.keystore','.apk','key.properties','local.properties','.env')
paths=subprocess.check_output(['git','ls-files','-z']).decode().split(chr(0))
for name in paths:
    if name.lower().endswith(bad):sys.exit('仓库存在私密或构建文件 '+name)
with zipfile.ZipFile(sys.argv[1]) as z:
    if z.testzip():sys.exit('APK 校验失败')
    from collections import Counter
    wavs=list(pathlib.Path("android/app/src/main/res/raw").glob("*.wav"))
    if not wavs or any(n.endswith(".mp3") for n in z.namelist()) or Counter(p.read_bytes() for p in wavs)!=Counter(z.read(n) for n in z.namelist() if n.endswith(".wav")):sys.exit("音频校验失败")
PY
sha256sum "$apk"
