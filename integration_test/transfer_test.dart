import 'dart:io';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
void main(){
 IntegrationTestWidgetsFlutterBinding.ensureInitialized();
 testWidgets('Gyro and eSpeak', (tester)async{
 const c=MethodChannel('ciyue/conversation');
 final dest=Directory('${(await getExternalStorageDirectory())!.path}/bench');
 await dest.create(recursive:true);
 final pairs=jsonDecode(await rootBundle.loadString('assets/packs/cases.json'));
 Future<void> say(String text,String lang)async{
 expect(await c.invokeMethod<String>('speak',{'language':lang,'local':true,'text':text}).timeout(const Duration(seconds:45)),'done');
 }
 await say('سلام دوستان، امروز هوا خوب است.','fa-IR');
 print('fallback passed');
 await c.invokeMethod('installGyro');
 for(int i=0;i<180&&!File('${dest.path}/offline').existsSync();i++) await Future.delayed(const Duration(seconds:1));
 expect(File('${dest.path}/offline').existsSync(),true);
 for(int i=0;i<25;i++){
 await say(pairs[i][0],'fa-IR');print('Gyro $i done');
 }
 await say('One of my valuable friends.','en-US');
 File('${dest.path}/ready').writeAsStringSync('ok');
 await Future.delayed(const Duration(seconds:14));
 },timeout:const Timeout(Duration(minutes:18)));
}