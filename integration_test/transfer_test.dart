import 'package:ciyue/services/offline_media.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ciyue/services/khatkhan.dart';
import 'package:ciyue/services/screen_ocr_preferences.dart';
import 'package:ciyue/services/image_ocr.dart';
import 'package:ciyue/services/store.dart';
import 'package:ciyue/services/bergamot/local_engine.dart';
import 'package:ciyue/services/bergamot/language_packs.dart';
import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';

void main(){
 IntegrationTestWidgetsFlutterBinding.ensureInitialized();
 testWidgets('K8 book OCR to speech', (tester)async{
 const c=MethodChannel('ciyue/conversation');
 final folder=await Directory.systemTemp.createTemp();
 final files=<XFile>[];
 for(final name in [runtimeArchive,...modelCatalogue['fa-en']!.map((e)=>e.name)]){
 final data=await rootBundle.load('assets/packs/$name');
 final f=await File('${folder.path}/$name').writeAsBytes(data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes));
 files.add(XFile(f.path));
 }
 await installPairs(['fa-en'],CancelToken(),(a,b){},imports:files);
 Future<File> fixture(String n) async {
 final data=await rootBundle.load('assets/packs/$n');
 return File('${folder.path}/$n').writeAsBytes(data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes));}
 final prefs=ScreenOcrPreferences();
 expect(await prefs.readActiveModels(),isEmpty);
 final dir=await Directory.systemTemp.createTemp();
 final source=File((await c.invokeMethod<String>('pickK8'))!);
 await stageKhatkhan(dir,source);
 print('PICKED K8 ZIP');
 final k8=await StoreService.instance.importLocalOcrModelDirectory(dir,name:'Khatkhan K8',scripts:['persian']);
 await prefs.writeActiveModel(ScreenOcrModelSelection(id:k8.itemId,name:'Khatkhan K8',directory:k8.installDir,scripts:['persian']));
 await prefs.deactivateModel(k8.installDir);
 final item=await StoreService.instance.importLocalOcrModelFiles([await fixture('ketab.zip')],name:'Ketab v10',scripts:['persian']);
 await prefs.writeActiveModel(ScreenOcrModelSelection(id:item.itemId,name:'Ketab v10',directory:item.installDir,scripts:['persian']));
 await dir.delete(recursive:true);
 print('OFFLINE INSTALLED ${(await prefs.readActiveModels()).single.name}');
 for(final page in ['0003.png','0007.png']){
 final result=await ImageOcr.recognize((await fixture(page)).path);
 print('OCR $page ${result.text.length}');
 expect(result.text.length,greaterThan(30));
 final text=result.text;
 final input=bookTranslationInput(text,'fa');
 print('SOURCE '+text.replaceAll('\n','|').substring(0,200));
 print('REFLOW '+input.replaceAll('\n','|').substring(0,200));
 final outputs=await translateLocally([text,input],'fa','en');
 print('BASE '+outputs.first.substring(0,200));
 final out=outputs.last.split(RegExp(r'\s+')).take(26).join(' ');
 print('TRANSLATION $out');
 expect(out,matches(RegExp('[A-Za-z]{3}')));
 final done=await c.invokeMethod<String>('speak',{'language':'en-US','local':true,'text':out});
 print('VOICE $done');
 expect(done,'done');}
 },timeout:const Timeout(Duration(minutes:6)));
}
