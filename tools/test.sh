#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
javac -encoding UTF-8 -d "$out" android/app/src/main/java/app/miaomiaoling/alarm/Schedule.java test/ScheduleTest.java
java -cp "$out" ScheduleTest
j=android/app/src/main/java/app/miaomiaoling/alarm
lib=android/app/libs/zxing-core-3.5.3.jar
javac -encoding UTF-8 -cp "$lib" -d "$out" "$j/Challenge.java" "$j/Proof.java" test/ChallengeTest.java
java -cp "$out:$lib" app.miaomiaoling.alarm.ChallengeTest
api="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}/platforms/android-36/android.jar"
if test -f "$api"; then
  javac -encoding UTF-8 -cp "$api" -d "$out" "$j/OutputPolicy.java" test/OutputTest.java
  java -cp "$out" app.miaomiaoling.alarm.OutputTest
fi
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
