set -euxo pipefail
adb shell getprop ro.product.cpu.abilist
adb shell dumpsys webviewupdate | head -15
adb install /tmp/tiny.apk
adb install /tmp/es.apk
adb shell settings put secure tts_default_synth com.reecedunn.espeak
adb shell monkey -p com.reecedunn.espeak 1 || true
sleep 4
adb shell input keyevent HOME
adb push /tmp/asr/models/en-fa.tzf.gz /sdcard/Download/
adb push /tmp/sample.wav /sdcard/Download/
for name in sample.wav en-fa.tzf.gz; do adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Download/$name; done
adb shell svc wifi disable
adb shell svc data disable
python -u ci1001/pick.py &
pid=$!
trap 'kill $pid || :; adb logcat -d -s AndroidRuntime TinyASR TextToSpeech chromium | tail -40' EXIT
flutter test integration_test/transfer_test.dart --flavor common -d emulator-5554 --timeout 8m
