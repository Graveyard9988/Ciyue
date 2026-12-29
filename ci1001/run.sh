set -euxo pipefail
adb shell getprop ro.product.cpu.abilist
adb shell dumpsys webviewupdate | head -15

adb install /tmp/es.apk
adb shell settings put secure tts_default_synth com.reecedunn.espeak
adb shell monkey -p com.reecedunn.espeak 1 || true
sleep 4
adb shell input keyevent HOME
adb install sherpa.apk
adb logcat -G 16M
adb logcat -c
path=/sdcard/Android/data/org.eu.mumulhl.ciyue/files/bench
(
 for i in $(seq 1 800);do
  if adb logcat -d -s VoiceUI | grep -q 'installed fa_IR-gyro-medium';then
   adb shell svc wifi disable
   adb shell svc data disable
   sleep 3
   adb shell touch "$path/offline"
   break
  fi
  sleep 2
 done
 for i in $(seq 1 600);do
  if adb shell test -f "$path/ready";then adb pull "$path" results; exit;fi
  sleep 2
 done
) &
pid=$!
trap 'kill $pid || true; adb logcat -d -s RouteTest VoiceUI AndroidRuntime DownloadManager | tail -65' EXIT
flutter test integration_test/transfer_test.dart --flavor common -d emulator-5554 --timeout 20m
test -f results/ready
test "$(adb logcat -d -s RouteTest |grep -c 'engine=org.woheller69.ttsengine.ciyue')" = 25
