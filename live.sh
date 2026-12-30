set -eu
mkdir evidence
adb install app-full-dev-release.apk
adb shell wm size 720x1440
adb shell wm density 300
adb shell am start -n org.eu.mumulhl.ciyue.full.dev/org.eu.mumulhl.ciyue.MainActivity
sleep 9
snap() {
  adb exec-out screencap -p >evidence/$1.png
  adb shell uiautomator dump /sdcard/s.xml >/dev/null || true
  adb pull /sdcard/s.xml evidence/$1.xml || true
  grep -oE '(text|content-desc)="[^"]+"' evidence/$1.xml | head -40 || true
}
snap home
adb shell input tap 216 1310
sleep 2
snap translate
