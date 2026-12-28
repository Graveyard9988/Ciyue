#!/bin/bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
test ! -e voice-source
mkdir voice-source
tar xzf companion-source.tar.gz -C voice-source
cd voice-source
cp "$here/VoiceImport.java" "$(dirname "$(find app/src/main -name MainActivity.kt|head -1)")/"
sed -i 's/applicationId = "org.woheller69.ttsengine.ciyue"/applicationId = "org.woheller69.ttsengine.ciyue.stable"/;s/versionCode = 36/versionCode = 37/;s/versionName = "3.5.1"/versionName = "3.6"/; /abiFilters.addAll/d' app/build.gradle.kts
sed -i '/<application$/i\    <instrumentation android:name="com.k2fsa.sherpa.onnx.tts.engine.VoiceImport" android:targetPackage="org.woheller69.ttsengine.ciyue.stable" />' app/src/main/AndroidManifest.xml
sed -i 's/SherpaTTS (Ciyue)/SherpaTTS (Stable)/g' app/src/main/res/values/strings.xml
tar czf ../stable-source.tar.gz .
bash gradlew --no-daemon :app:assembleRelease
