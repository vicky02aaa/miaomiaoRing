#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
javac -encoding UTF-8 -d "$out" android/app/src/main/java/app/miaomiaoling/alarm/Schedule.java test/ScheduleTest.java
java -cp "$out" ScheduleTest
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
