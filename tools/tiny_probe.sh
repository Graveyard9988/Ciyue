set -eu
adb shell dumpsys webviewupdate | head -15
mkdir -p tmp/classes tmp/dex
cd tmp
cat >AndroidManifest.xml <<'EOF'
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="test.tiny"><uses-sdk android:minSdkVersion="26" android:targetSdkVersion="31"/><uses-permission android:name="android.permission.INTERNET"/><application android:usesCleartextTraffic="true"><activity android:name=".Main" android:exported="true"/></application></manifest>
EOF
cat > Main.java <<'EOF'
package test.tiny;
import android.webkit.*;
public class Main extends android.app.Activity {
 public void onCreate(android.os.Bundle b){
 super.onCreate(b);
 WebView w=new WebView(this);setContentView(w);w.getSettings().setJavaScriptEnabled(true);
 w.setWebChromeClient(new WebChromeClient(){public boolean onConsoleMessage(ConsoleMessage m){android.util.Log.i("TinyTest",m.message());return true;}});
 w.loadUrl("http://127.0.0.1:8976/");
 }
}
EOF
export PATH="$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V |tail -1):$PATH"
JAR=$(ls "$ANDROID_HOME"/platforms/*/android.jar|sort -V|tail -1)
javac -source 8 -target 8 -cp "$JAR" -d classes Main.java
d8 --lib "$JAR" --min-api 26 --output dex classes/test/tiny/*.class
aapt2 link -I "$JAR" --manifest AndroidManifest.xml -o app.apk
zip -j app.apk dex/classes.dex
keytool -genkeypair -keystore debug.jks -storepass android -keypass android -alias debug -dname CN=Test -keyalg RSA
apksigner sign --ks debug.jks --ks-pass pass:android app.apk
adb install app.apk
adb reverse tcp:8976 tcp:8976
python - <<'PY'
from pathlib import Path
import re,urllib.request,gzip
from concurrent.futures import ThreadPoolExecutor
s=Path('../lib/services/tinytranslate/script.dart').read_text().split('"""')[1]
Path('local.js').write_text(s)
Path('index.html').write_text('''<script src="local.js"></script><script>
console.log(navigator.userAgent);
runModel('en','fa',['Hello','','Hello\\n\\nGoodbye']).then(x=>console.log(JSON.stringify(x))).catch(e=>console.log(String(e)));
</script>''')
def fetch(name):
 url='https://raw.githubusercontent.com/dkaraush/tinytranslate/7a5531ca12c0712394664dd7dc9f94d888c9a6c5/'+name
 data=urllib.request.urlopen(url).read()
 Path(name.split('/')[-1]).write_bytes(gzip.decompress(data) if name.endswith('.gz') else data)
list(ThreadPoolExecutor(5).map(fetch,['web/tinytranslate.wasm']+['models/'+k+'.ttpack.gz' for k in ['core','en','en_in','fa','fa_out']]))
PY
python -m http.server 8976 --bind 127.0.0.1 &
pid=$!
sleep 1
adb shell am start -n test.tiny/.Main
sleep 15
adb logcat -d -s TinyTest:I chromium:E
kill "$pid"
