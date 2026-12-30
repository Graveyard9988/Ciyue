set -euo pipefail
sleep 10
adb shell getprop ro.product.cpu.abilist
adb shell mkdir -p /sdcard/Download
for f in givia.gguf;do
 adb push "/tmp/$f" "/sdcard/Download/$f"
 adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Download/$f
done
adb shell svc wifi disable
adb shell svc data disable
python3 -u ci1001/pick.py &
pid=$!
trap 'kill $pid || :; adb logcat -d |grep -Ei "transcribe|givia|Fatal signal|AndroidRuntime|OutOfMemory|ggml" |tail -65' EXIT
flutter test integration_test/pair_test.dart --dart-define=GIVIA_DEVICE_TEST=true --flavor common -d emulator-5554 --timeout 65m