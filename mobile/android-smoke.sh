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
for x in 64 192 448 576 320; do
 adb shell input tap "$x" 1150
 sleep 4
 adb shell pidof "$package"
 focused
done
adb logcat -d -s flutter AndroidRuntime > /tmp/mobile.log
if grep -Ei 'Unhandled Exception|FATAL EXCEPTION|overflowed by|EXCEPTION CAUGHT|ErrorWidget' /tmp/mobile.log; then
 exit 1
fi
grep -i 'flutter' /tmp/mobile.log | head -6
# CI diagnostics for the emulator, not physical device frame rates.
adb logcat -d -s ActivityTaskManager | grep "Displayed $package" | tail -1 || true
adb shell dumpsys meminfo "$package" | grep -E 'TOTAL PSS|TOTAL RSS|Native Heap|Dalvik Heap' || true
adb shell dumpsys gfxinfo "$package" | grep -E 'Total frames|Janky frames|percentile' || true
adb shell dumpsys cpuinfo | grep "$package" | head -2 || true
