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
/tmp/scrcpy-linux-x86_64-v3.3.1/scrcpy --no-window --no-video --no-playback --audio-source=output --audio-codec=raw --record=/tmp/device.wav &
rec=$!
flutter test integration_test/transfer_test.dart --flavor common -d emulator-5554 --timeout 8m
sleep 4
kill -INT "$rec" || true
sleep 3
ls -l /tmp/device.wav
ffmpeg -v error -i /tmp/device.wav -ac 1 -ar 16000 -f s16le /tmp/raw.pcm
ffmpeg -v error -f s16le -ar 16000 -ac 1 -i /tmp/raw.pcm -af 'volume=24dB,silenceremove=start_periods=1:start_threshold=-48dB:start_silence=0.1:stop_periods=-1:stop_duration=1:stop_threshold=-48dB:stop_silence=0.4' /tmp/play.wav
ffmpeg -i /tmp/play.wav -af volumedetect -f null - 2>&1 |tail -14
test $(stat -c%s /tmp/play.wav) -gt 96000