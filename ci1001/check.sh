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
trap 'sleep 10; adb logcat -b crash -d | head -80; kill $pid || :; adb logcat -d |grep -Ei "flutter|Fatal signal|AndroidRuntime|OutOfMemory|ggml" |tail -60' EXIT
apk=$(find build/app/outputs/flutter-apk -name '*.apk'|head -1)
unzip -l "$apk" | grep -E 'lib(ciyue_givia|flutter).so'
adb install --abi arm64-v8a -r -t "$apk"
pkg=$(adb shell pm list packages | tr -d '\r'|grep org.eu.mumulhl.ciyue|cut -d: -f2)
adb shell dumpsys package "$pkg"|grep primaryCpuAbi
adb shell getprop ro.dalvik.vm.native.bridge
adb shell run-as "$pkg" mkdir -p no_backup
adb shell -T "run-as $pkg sh -c 'cat > no_backup/givia-v6-q5.gguf'" </tmp/givia.gguf
adb shell run-as "$pkg" sha256sum no_backup/givia-v6-q5.gguf |grep ee3222d07dd626801f58e66351ce1b74138ddac17565bd80b424cf03e31dd3a0
adb logcat -c
adb shell monkey -p "$pkg" 1
for i in $(seq 1 900);do
 sleep 6
 adb logcat -d -s flutter:I >/tmp/res
 if grep -q ARM_PASS /tmp/res;then grep -q android_arm64 /tmp/res;exit 0;fi
 if grep -q ARM_FAIL /tmp/res || ! adb shell pidof "$pkg";then exit 1;fi
done
exit 1