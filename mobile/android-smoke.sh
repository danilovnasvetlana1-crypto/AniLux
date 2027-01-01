#!/usr/bin/env bash
set -eu
adb shell input keyevent 82
adb shell wm size 720x1440
adb shell wm density 320
adb install -r app-debug.apk
adb logcat -c
adb shell am start -W -n app.anilux.anilux/.MainActivity
sleep 18
adb shell dumpsys window | grep mCurrentFocus | grep app.anilux.anilux
for x in 216 360 504 648 72; do
 adb shell input tap "$x" 1310
 sleep 5
 adb shell pidof app.anilux.anilux
 adb shell dumpsys window | grep mCurrentFocus | grep app.anilux.anilux
done
adb logcat -d -s flutter AndroidRuntime > /tmp/mobile.log
if grep -Ei 'Unhandled Exception|FATAL EXCEPTION|overflowed by|EXCEPTION CAUGHT|ErrorWidget' /tmp/mobile.log; then
 tail -100 /tmp/mobile.log
 exit 1
fi
grep -i 'flutter' /tmp/mobile.log | head -6
