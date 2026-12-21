set -eu
python -u probe.py >hits 2>&1 &
adb reverse tcp:8443 tcp:8443
adb reverse tcp:8444 tcp:8444
adb install -r $(find build/app/outputs/flutter-apk -name '*.apk'|head -1)
adb logcat -c
adb shell am start -n org.eu.mumulhl.ciyue.full.dev/org.eu.mumulhl.ciyue.MainActivity
sleep 35
cat hits
adb logcat -d | grep -Ei "flutter|chromium|FATAL EXCEPTION|CertPath" | tail -35 || true
for path in /allowed /next /pixel /rendered /denied /loop /downgrade; do grep -qx "8443 $path" hits; done
! grep -q '^8444 ' hits || exit 1
test "$(grep -cx '8443 /loop' hits)" = 1
echo WEBVIEW_PASS
