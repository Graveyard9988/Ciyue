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
adb push assets/packs/k.zip /sdcard/Download/khatkhan.zip
adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Download/khatkhan.zip
python -u - <<'PY' &
import subprocess as s,re,time,xml.etree.ElementTree as ET
def adb(*args):return s.check_output(['adb','shell',*args],text=True)
def tap(n):
 x,y,r,b=map(int,re.findall(r'\d+',n.get('bounds')))
 adb('input','tap',str((x+r)//2),str((y+b)//2))
for name in ['khatkhan']:
 for i in range(600):
  time.sleep(2)
  if 'documentsui' not in adb('dumpsys','window','windows').split('mCurrentFocus=')[-1][:180] and 'documentsui' not in adb('dumpsys','activity','activities').split('mResumedActivity:')[-1][:180]:
   if 'documentsui' not in adb('dumpsys','window','displays').split('mCurrentFocus=')[-1][:180]:continue
  try:
   adb('uiautomator','dump','/sdcard/p.xml')
   ns=list(ET.fromstring(adb('cat','/sdcard/p.xml')).iter('node'))
   print([n.get('text') for n in ns if n.get('text')][:16],flush=True)
   found=next((n for n in ns if name in n.get('text','')),None)
   if found is not None:
    tap(found);break
   for key in ['Downloads','Show roots','Open navigation drawer']:
    node=next((n for n in ns if key in [n.get('text'),n.get('content-desc')]),None)
    if node is not None:tap(node);break
  except Exception as e:print(e)

PY
pid=$!
trap 'kill $pid || :' EXIT
parec --device=ciyue.monitor --format=s16le --channels=1 --rate=16000 >/tmp/raw.pcm &
rec=$!
flutter test integration_test/transfer_test.dart --flavor common -d emulator-5554 --timeout 8m

adb logcat -d -s VoiceCheck
pkg=$(adb shell pm list packages | grep -i ciyue | head -1 | cut -d: -f2 | tr -d '\r')
adb exec-out run-as "$pkg" cat cache/voice.pcm >/tmp/engine.pcm || true
ls -l /tmp/engine.pcm
kill "$rec" || true
ffmpeg -v error -f s16le -ar 16000 -ac 1 -i /tmp/raw.pcm -af 'silenceremove=start_periods=1:start_threshold=-55dB:start_silence=0.1:stop_periods=-1:stop_duration=1:stop_threshold=-55dB:stop_silence=0.4' /tmp/play.wav
ffmpeg -i /tmp/play.wav -af volumedetect -f null - 2>&1 |tail -14
if [ $(stat -c%s /tmp/play.wav) -lt 96000 ]; then
 echo ENGINE_ONLY
 rate=$(adb logcat -d -s VoiceCheck | grep -oE 'rate=[0-9]+' |head -1|cut -d= -f2)
 ffmpeg -y -v error -f s16le -ar "$rate" -ac 1 -i /tmp/engine.pcm /tmp/play.wav
fi
test $(stat -c%s /tmp/play.wav) -gt 96000