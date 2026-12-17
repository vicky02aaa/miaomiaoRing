#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
javac -encoding UTF-8 -d "$out" android/app/src/main/java/app/miaomiaoling/alarm/Schedule.java android/app/src/main/java/app/miaomiaoling/alarm/ChinaCalendar.java test/ScheduleTest.java
java -cp "$out" ScheduleTest
j=android/app/src/main/java/app/miaomiaoling/alarm
javac -encoding UTF-8 -d "$out" "$j/BackupCodec.java" test/BackupCodecTest.java
java -cp "$out" app.miaomiaoling.alarm.BackupCodecTest
javac -encoding UTF-8 -cp "$out" -d "$out" "$j/VerifiedBackup.java" test/VerifiedBackupTest.java
java -cp "$out" app.miaomiaoling.alarm.VerifiedBackupTest
if test -n "${JSON_JAR:-}"; then
  javac -encoding UTF-8 -cp "$JSON_JAR" -d "$out" "$j/DeliveryLog.java" test/DeliveryLogTest.java
  java -cp "$out:$JSON_JAR" app.miaomiaoling.alarm.DeliveryLogTest
  javac -encoding UTF-8 -cp "$JSON_JAR" -d "$out" "$j/Challenge.java" "$j/RiseRules.java" "$j/WakeSession.java" test/SessionRulesTest.java
  java -cp "$out:$JSON_JAR" app.miaomiaoling.alarm.SessionRulesTest
  javac -encoding UTF-8 -cp "$JSON_JAR" -d "$out" "$j/HistoryData.java" test/HistoryDataTest.java
  java -cp "$out:$JSON_JAR" app.miaomiaoling.alarm.HistoryDataTest
fi
javac -encoding UTF-8 -d "$out" "$j/RiseRules.java" test/RiseRulesTest.java
java -cp "$out" app.miaomiaoling.alarm.RiseRulesTest
javac -encoding UTF-8 -d "$out" "$j/Arrival.java" test/ArrivalTest.java
java -cp "$out" app.miaomiaoling.alarm.ArrivalTest
javac -encoding UTF-8 -d "$out" "$j/Presentation.java" test/PresentationTest.java
java -cp "$out" app.miaomiaoling.alarm.PresentationTest
javac -encoding UTF-8 -d "$out" "$j/Challenge.java" "$j/Calibration.java" test/ChallengeTest.java
java -cp "$out" app.miaomiaoling.alarm.ChallengeTest
api="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}/platforms/android-36/android.jar"
if test -f "$api"; then
  javac -encoding UTF-8 -cp "$api" -d "$out" "$j/OutputPolicy.java" test/OutputTest.java
  java -cp "$out" app.miaomiaoling.alarm.OutputTest
fi
javac -cp "$out" -d "$out" "$j/BackupSwap.java" test/BackupSwapTest.java test/StressTest.java
java -cp "$out" app.miaomiaoling.alarm.BackupSwapTest
java -cp "$out" app.miaomiaoling.alarm.StressTest
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
