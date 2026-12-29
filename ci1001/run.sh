set -euxo pipefail
adb shell getprop ro.product.cpu.abilist
adb shell dumpsys webviewupdate | head -15

adb install /tmp/es.apk
adb shell settings put secure tts_default_synth com.reecedunn.espeak
adb shell monkey -p com.reecedunn.espeak 1 || true
sleep 4
adb shell input keyevent HOME
adb shell svc wifi disable
adb shell svc data disable
adb shell media volume --stream 3 --set 12 || true
path=/sdcard/Android/data/org.eu.mumulhl.ciyue/files/bench
(
 for i in $(seq 1 800);do
  if adb shell test -f "$path/ready";then adb pull "$path" results;exit;fi
  sleep 2
 done
) &
pid=$!
trap 'kill $pid || true' EXIT
flutter test integration_test/transfer_test.dart --flavor common -d emulator-5554 --timeout 20m
test -f results/ready