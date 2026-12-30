set -eu
mkdir evidence
sleep 18
adb shell settings put global hide_error_dialogs 1
adb install test.apk
adb shell wm size 540x960
adb shell wm density 240
adb shell dumpsys webviewupdate |head -5
sleep 10
adb shell input keyevent BACK
adb shell am start -n org.eu.mumulhl.ciyue.full.dev/org.eu.mumulhl.ciyue.MainActivity
sleep 10
snap() {
  adb exec-out screencap -p >evidence/$1.png
  timeout 12 adb shell uiautomator dump /sdcard/s.xml >/dev/null || true
  adb pull /sdcard/s.xml evidence/$1.xml || true
  grep -oE '(text|content-desc)="[^"]+"' evidence/$1.xml | head -40 || true
}
for i in 1 2 3 4 5; do
  snap home
  if grep -q "aerr_close" evidence/home.xml; then adb shell input tap 222 479; sleep 6; else break; fi
done
adb shell input tap 161 820
sleep 2
snap translate
adb shell input tap 138 166
sleep 2
adb shell input text Bonjour
sleep 2
snap input
adb shell input tap 266 375
sleep 12
snap web
sleep 48
snap result
app=org.eu.mumulhl.ciyue.full.dev
pid=$(adb shell pidof "$app" | tr -d '\r')
result=0
grep -qiE 'text="(Hello|Good morning|Good day)[.!]?"' evidence/result.xml || result=1
if [ "$API" = 36 ]; then
  adb root
  adb wait-for-device
  sleep 3
  renderer=$(adb shell ps -A | awk '/sandboxed_process.*org.chromium.content.app.SandboxedProcessService/ {print $2;exit}')
  test -n "$renderer"
  adb shell kill -9 "$renderer"
  sleep 6
  snap stopped
  test "$(adb shell pidof "$app" | tr -d '\r')" = "$pid"
  grep -q Retry evidence/stopped.xml
  adb shell input tap 465 185
  sleep 22
  snap retry
  grep -qiE 'text="(Hello|Good morning|Good day)[.!]?"' evidence/retry.xml
fi
adb logcat -d -s chromium | grep -Ei 'crash|ERROR|CONSOLE' |tail -8 || true
exit "$result"
