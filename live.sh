set -eu
mkdir evidence
adb install test.apk
adb shell wm size 540x960
adb shell wm density 240
adb shell dumpsys webviewupdate |head -5
adb shell am start -n org.eu.mumulhl.ciyue.full.dev/org.eu.mumulhl.ciyue.MainActivity
sleep 10
snap() {
  adb exec-out screencap -p >evidence/$1.png
  timeout 12 adb shell uiautomator dump /sdcard/s.xml >/dev/null || true
  adb pull /sdcard/s.xml evidence/$1.xml || true
  grep -oE '(text|content-desc)="[^"]+"' evidence/$1.xml | head -40 || true
}
snap home
adb shell input tap 160 885
sleep 2
snap translate
adb shell input tap 138 166
sleep 2
adb shell input text Bonjour
sleep 2
snap input
adb shell input tap 266 365
sleep 12
snap web
sleep 48
snap result
adb shell pidof org.eu.mumulhl.ciyue.full.dev
adb logcat -d -s chromium | grep -Ei 'crash|ERROR|CONSOLE' |tail -8 || true
grep -iE 'Hello|Good morning|Good day' evidence/result.xml
