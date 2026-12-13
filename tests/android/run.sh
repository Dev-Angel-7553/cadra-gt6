#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Run after scripts/build-apk.sh has compiled the app.
set -eu
cd "$(dirname "$0")/../.."
classpath="build/apk/classes:$ANDROID_HOME/platforms/android-36/android.jar"
mkdir -p build/tests
javac --release 8 -cp "$classpath" -d build/tests tests/android/*Test.java
java -ea -cp "build/tests:$classpath" dev.cadra.gt6.HostReadyTest
java -ea -cp "build/tests:$classpath" dev.cadra.gt6.FirmwareTest
java -ea -cp "build/tests:$classpath" dev.cadra.gt6.BootStatsTest
java -ea -cp "build/tests:$classpath" dev.cadra.gt6.ExitSummaryTest
java -ea -cp "build/tests:$classpath" dev.cadra.gt6.PhoneDisplayTest
java -ea -cp "build/tests:$classpath" dev.cadra.gt6.CameraYuvTest
java -ea -cp "build/tests:$classpath" dev.cadra.gt6.NetworkReportTest
java -ea -cp "build/tests:$classpath" dev.cadra.gt6.AppCrashesTest
java -ea -cp "build/tests:$classpath" dev.cadra.gt6.GpuDriverTest
