set -eu
adb install -r "$(find build/app/outputs/flutter-apk -name '*.apk'|head -1)"
pkg=org.eu.mumulhl.ciyue.full.dev
adb logcat -c
trap 'adb logcat -d -v brief flutter:I AndroidRuntime:E "*:S" | tail -60' EXIT
adb shell am start -n $pkg/org.eu.mumulhl.ciyue.MainActivity
wait_log(){
 for i in $(seq 1 180);do
 adb logcat -d -v brief flutter:I '*:S' >logfile
 if grep "$1" logfile;then return 0;fi
 sleep 1
 done
 return 1
}
wait_log 'PROBE ready'
adb shell am start -a android.intent.action.SEARCH --es query CiyueReaderTest -p $pkg
wait_log 'PROBE done'
grep 'PROBE processText.*CiyueReaderTest' logfile
