#!/usr/bin/env bash
set -eu
export PATH="$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
image="system-images;android-30;google_apis;x86_64"
sudo chown "$(whoami)" /dev/kvm
sdkmanager "emulator" "$image" >/dev/null
echo no | avdmanager create avd --force -n aurora -k "$image" --device pixel_2
emulator -avd aurora -no-window -no-audio -no-boot-anim -gpu swiftshader_indirect -no-snapshot > /tmp/emulator.log 2>&1 &
trap 'adb emu kill || true' EXIT
timeout 200 adb wait-for-device
timeout 240 bash -c 'until adb shell getprop sys.boot_completed | grep -q 1; do sleep 3; done'
adb shell input keyevent 82
adb shell wm size 720x1440
adb shell wm density 320
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb logcat -c
adb shell am start -W -n app.anilux.anilux/.MainActivity
sleep 14
for x in 216 360 504 648 72; do
 adb shell input tap "$x" 1290
 sleep 5
 adb shell pidof app.anilux.anilux
done
adb logcat -d -s flutter AndroidRuntime > /tmp/mobile.log
if grep -Ei 'Unhandled Exception|FATAL EXCEPTION|overflowed by|EXCEPTION CAUGHT|ErrorWidget' /tmp/mobile.log; then
 tail -100 /tmp/mobile.log
 exit 1
fi
grep -i 'flutter' /tmp/mobile.log | head -6
