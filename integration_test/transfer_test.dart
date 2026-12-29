import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ciyue/services/tiny_asr.dart';
import 'package:ciyue/services/bergamot/local_engine.dart';
import 'package:ciyue/services/bergamot/language_packs.dart';
import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';

void main(){
 IntegrationTestWidgetsFlutterBinding.ensureInitialized();
 testWidgets('ARM64 import and local file translation', (tester)async{
 const c=MethodChannel('ciyue/conversation');
 expect(await tinyAvailable(),true);
 for(final model in [true,false]){
 print('PICK $model');
 expect(await c.invokeMethod<bool>('pickImport',{'model':model}),true);
 if(model){
 expect(await c.invokeMethod<bool>('tinyInstall'),true);
 print('MODEL INSTALLED');
 }
 }
 final pcm=(await c.invokeMethod<Uint8List>('mediaPcm'))!;
 print('PCM ${pcm.length}');
 final text=(await tinyDecode(pcm,'fa')).text;
 print('TRANSCRIPT $text');
 expect(text,isNotEmpty);
 final folder=await Directory.systemTemp.createTemp();
 final files=<XFile>[];
 for(final name in [runtimeArchive,...modelCatalogue['fa-en']!.map((e)=>e.name)]){
 final data=await rootBundle.load('assets/packs/$name');
 final f=await File('${folder.path}/$name').writeAsBytes(data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes));
 files.add(XFile(f.path));
 }
 await installPairs(['fa-en'],CancelToken(),(a,b){},imports:files);
 final pre=await c.invokeMethod<String>("speak",{"language":"en-US","local":true,"text":"Offline speech test"});print("PREVOICE $pre");
 final out=(await translateLocally([text],'fa','en')).single;
 print('TRANSLATION $out');
 expect(out,contains(RegExp('[A-Za-z]')));
 final done=await c.invokeMethod<String>('speak',{'language':'en-US','local':true,'text':out});
 print('VOICE $done');
 expect(done,'done');
 },timeout:const Timeout(Duration(minutes:6)));
}
