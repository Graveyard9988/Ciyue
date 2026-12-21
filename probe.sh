set -eu
timeout 80 adb install -r $(find build/app/outputs/flutter-apk -name '*.apk'|head -1)
pkg=org.eu.mumulhl.ciyue.full.dev
for n in "$@"; do
  timeout 15 adb shell am force-stop $pkg
  timeout 15 adb logcat -c
  timeout 15 adb shell am start --es route "/$n" -n $pkg/org.eu.mumulhl.ciyue.MainActivity
  for i in $(seq 1 28); do sleep 2; timeout 8 adb logcat -d -v brief flutter:I '*:S' >page.log; if grep -Eq 'LIVE DONE|Unhandled Exception' page.log;then break;fi;done
  grep -E 'LIVE |E/flutter|^.*#[0-6] ' page.log | head -32 || true
  cat page.log >>probe.log
  timeout 15 adb logcat -d | grep -Ei 'FATAL EXCEPTION|crash_dump|OutOfMemory' |tail -4 || true
  if grep -q 'Unhandled Exception' page.log;then exit 1;fi
done
test "$(grep -c 'LIVE page' probe.log)" = 3
if [ "$1" = 0 ];then grep -q 'LIVE list .*applied=true' probe.log;fi
