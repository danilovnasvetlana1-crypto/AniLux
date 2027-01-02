#!/usr/bin/env bash
set -eu
package=app.anilux.anilux
dump_log(){
 adb logcat -d -s flutter AndroidRuntime ActivityTaskManager | tail -120
}
trap 'if [ "$?" != 0 ]; then dump_log; fi' EXIT
adb shell input keyevent 82
adb shell wm size 640x1280
adb shell wm density 320
adb shell settings put global animator_duration_scale 1
adb install -r app-debug.apk
adb logcat -c
# Software rendering avoids Vulkan emulation on CPU-only CI hosts.
adb shell am start -n "$package/.MainActivity" --ez enable-impeller false --ez enable-software-rendering true
focused(){
 adb shell dumpsys window windows | grep -E 'mCurrentFocus|mFocusedApp' | grep "$package" || adb shell dumpsys window | grep mCurrentFocus | grep "$package"
}
for i in $(seq 1 36); do
 sleep 2
 if adb logcat -d -s ActivityTaskManager | grep -q "Displayed $package"; then break; fi
 if [ "$i" = 36 ]; then exit 1; fi
done
focused
mkdir -p ice-captures
for x in 192 320 448 576 64; do
 adb shell input tap "$x" 1150
 sleep 4
 if [ "$x" = 320 ]; then
   adb exec-out screencap -p > ice-captures/globe.png
   adb shell input swipe 460 850 156 850 400
   sleep 1
   adb shell input keyevent BACK
   sleep 1
 fi
 adb shell pidof "$package"
 focused
done
# Use a clean, guest-only emulator. Keep the ARM build and real accounts untouched.
mkdir -p ice-captures
capture(){
  adb exec-out screencap -p > "ice-captures/$1.png"
}
tap(){
  adb shell input tap "$1" "$2"
}
sleep 8
capture home
tap 472 105
sleep 2
capture inbox
adb shell input keyevent BACK
sleep 1
tap 292 105
sleep 2
capture day
tap 292 105
sleep 1
sleep 8
capture rotation
adb shell input swipe 536 436 98 436 550
sleep 1
capture swiped
tap 448 1140
sleep 1
capture mascot-rest
sleep 3.2
capture mascot-run
tap 272 912
capture touch
sleep 1
capture melted
tap 192 1140
capture loading
sleep 12
capture catalog
tap 475 202
sleep .32
capture swirl
sleep 1
sleep 6
capture draw
tap 421 970
sleep 4
capture reroll
adb shell input keyevent BACK
sleep 1
tap 192 1140
sleep 1
tap 565 202
sleep 1
capture modes
tap 430 300
sleep 2
capture compact
adb shell input swipe 300 950 300 545 420
sleep 1
capture shelf
tap 91 595
sleep .2
capture zoom
sleep 3
capture title
adb shell input keyevent BACK
sleep 1
tap 64 1136
sleep 1
adb shell input swipe 328 914 328 340 480
sleep 1
capture resume

adb logcat -d -s flutter AndroidRuntime > /tmp/mobile.log
if grep -Ei 'Unhandled Exception|FATAL EXCEPTION|overflowed by|EXCEPTION CAUGHT|ErrorWidget' /tmp/mobile.log; then
 exit 1
fi
grep "ICE_CHECK" /tmp/mobile.log || true
grep -i "flutter" /tmp/mobile.log | head -6
# CI diagnostics for the emulator, not physical device frame rates.
adb logcat -d -s ActivityTaskManager | grep "Displayed $package" | tail -1 || true
adb shell dumpsys meminfo "$package" | grep -E 'TOTAL PSS|TOTAL RSS|Native Heap|Dalvik Heap' || true
adb shell dumpsys gfxinfo "$package" | grep -E 'Total frames|Janky frames|percentile' || true
adb shell dumpsys cpuinfo | grep "$package" | head -2 || true

# Exercise the manifest renderer without software or engine overrides.
adb shell am force-stop "$package"
adb logcat -c
adb shell am start -n "$package/.MainActivity"
sleep 12
adb logcat -d -s flutter | grep -iE 'impeller|rendering backend' | tee ice-captures/backend.txt || true
capture gpu-home
tap 192 1150 &
transition_pid=$!
for i in 1 2 3 4; do capture "transition-$i"; done
wait "$transition_pid"
sleep 1
tap 64 1150
sleep 1
tap 192 1150
sleep 2
capture gpu-catalog
tap 320 1150
sleep 2
capture gpu-menu
adb shell input swipe 480 1020 120 1020 560
sleep 2
capture gpu-spin
adb shell input keyevent BACK
sleep 1
tap 64 1150
sleep 2
tap 472 105
sleep 2
capture gpu-inbox
focused
adb logcat -d -s flutter AndroidRuntime > /tmp/gpu.log
if grep -Ei 'Unhandled Exception|FATAL EXCEPTION|overflowed by|EXCEPTION CAUGHT|ErrorWidget' /tmp/gpu.log; then exit 1; fi
