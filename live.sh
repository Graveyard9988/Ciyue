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
for i in 1 2 3; do
  snap home
  if grep -q "Quickstep isn't responding" evidence/home.xml; then adb shell input tap 222 479; sleep 4; else break; fi
done
adb shell input tap 161 820
sleep 2
snap translate
adb shell input tap 138 166
sleep 2
adb shell input text Bonjour
sleep 2
snap input
adb shell input tap 266 362
sleep 12
snap web
sleep 48
snap result
adb shell pidof org.eu.mumulhl.ciyue.full.dev || true
adb logcat -d -s chromium | grep -Ei 'crash|ERROR|CONSOLE' |tail -8 || true
grep -iE 'Hello|Good morning|Good day' evidence/result.xml
