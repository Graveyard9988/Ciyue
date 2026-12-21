set -eu
adb install -r $(find build/app/outputs/flutter-apk -name '*.apk'|head -1)
pkg=org.eu.mumulhl.ciyue.full.dev
for n in 0 11 1 2 4 5 6 7 8 9 10 3; do
  adb shell am force-stop $pkg
  adb logcat -c
  adb shell am start --es route "/$n" -n $pkg/org.eu.mumulhl.ciyue.MainActivity
  for i in $(seq 1 36); do sleep 2; adb logcat -d -v brief flutter:I '*:S' >page.log; if grep -Eq 'LIVE DONE|Unhandled Exception' page.log;then break;fi;done
  grep -E 'LIVE |E/flutter|^.*#[0-6] ' page.log | head -32 || true
  cat page.log >>probe.log
  adb logcat -d | grep -Ei 'FATAL EXCEPTION|crash_dump|OutOfMemory' |tail -4 || true
  if grep -q 'Unhandled Exception' page.log;then exit 1;fi
done
test "$(grep -c 'LIVE page' probe.log)" = 12
grep -q 'LIVE list .*applied=true' probe.log
