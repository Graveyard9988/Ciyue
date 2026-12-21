set -eu
adb install -r $(find build/app/outputs/flutter-apk -name '*.apk'|head -1)
adb logcat -c
adb shell am start -n org.eu.mumulhl.ciyue.full.dev/org.eu.mumulhl.ciyue.MainActivity
adb logcat -v brief flutter:I '*:S' >probe.log &
for i in $(seq 1 65);do sleep 5; if grep -q 'LIVE DONE' probe.log;then break;fi;done
grep -E 'LIVE |E/flutter' probe.log | tail -80
grep -q 'LIVE DONE' probe.log
test "$(grep -c 'LIVE page' probe.log)" = 12
