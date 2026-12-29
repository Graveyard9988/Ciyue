import 'dart:convert';
import 'package:path_provider/path_provider.dart';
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
 for(final name in [runtimeArchive,...([...modelCatalogue['fa-en']!,...modelCatalogue['en-fa']!]).map((e)=>e.name)]){
 final data=await rootBundle.load('assets/packs/$name');
 final f=await File('${folder.path}/$name').writeAsBytes(data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes));
 files.add(XFile(f.path));
 }
 await installPairs(['fa-en','en-fa'],CancelToken(),(a,b){},imports:files);
 Future<File> fixture(String n) async {
 final data=await rootBundle.load('assets/packs/$n');
 return File('${folder.path}/$n').writeAsBytes(data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes));}

 final spec=jsonDecode(await rootBundle.loadString('assets/packs/cases.json'));
 final String lang=spec[0];
 final target=lang=='fa'?'en':'fa';
 final sentences=[for(final a in spec[2]) a[0] as String];
 final dest=Directory('${(await getExternalStorageDirectory())!.path}/bench');
 await dest.create(recursive:true);
 void save(String name,String value)=>File('${dest.path}/$name').writeAsStringSync(value);
 final prefs=ScreenOcrPreferences();
 Future<String> install(String name,String script)async{
 final dir=await Directory.systemTemp.createTemp();
 if(name=='k') await stageKhatkhan(dir,await fixture('k.zip'));
 final item=name=='k'? await StoreService.instance.importLocalOcrModelDirectory(dir,name:'Khatkhan K8',scripts:[script]):await StoreService.instance.importLocalOcrModelFiles([await fixture('$name.zip')],name:name,scripts:[script]);
 await prefs.writeActiveModel(ScreenOcrModelSelection(id:item.itemId,name:name,directory:item.installDir,scripts:[script]));
 await dir.delete(recursive:true);
 return item.installDir;
 }
 final installed=await install(lang=='fa'?'k':'ketab','persian');
 Future<void> read(String page)async{
 try{final r=await ImageOcr.recognize((await fixture(page)).path);save('$page.txt',r.text);print('OCR $page ${r.text.length}');}
 catch(e){print('READFAIL $page $e');save('$page.txt','');}
 }
 for(final page in spec[1]) await read(page);
 if(lang=='en'){await prefs.deactivateModel(installed);await install('latin','latin');}
 for(int i=0;i<25;i++) await read('s$i.png');
 final alt=[for(final s in sentences) lang=='fa'?s.replaceAll('‌',' '):s.replaceFirstMapped(RegExp(r'^It was not until (.+?) that (.+)
 save('translations.json',jsonEncode(outputs));
 for(int i=0;i<25;i++){
 print('TRANSLATED $i ${outputs[i]}');
 try{
 final done=await c.invokeMethod<String>('speak',{'language':lang=='en'?'en-US':'fa-IR','local':true,'text':sentences[i]}).timeout(const Duration(seconds:40));
 print('VOICE $i $done');
 }catch(e){print('SPEECHFAIL $i $e');}
 }
 save('ready','ok');
 await Future.delayed(const Duration(seconds:16));
 expect(outputs.length,25);
 expect(outputs.every((s)=>s.trim().isNotEmpty),true);
 },timeout:const Timeout(Duration(minutes:18)));
}),(m)=> 'Only after ${m[1]}, ${m[2]}')];
 final alt2=[for(final s in sentences) lang=='fa'?s.replaceAll('‌',''):s.replaceFirstMapped(RegExp(r'^It was not until (.+?) that (.+)
 save('translations.json',jsonEncode(outputs));
 for(int i=0;i<25;i++){
 print('TRANSLATED $i ${outputs[i]}');
 try{
 final done=await c.invokeMethod<String>('speak',{'language':lang=='en'?'en-US':'fa-IR','local':true,'text':sentences[i]}).timeout(const Duration(seconds:40));
 print('VOICE $i $done');
 }catch(e){print('SPEECHFAIL $i $e');}
 }
 save('ready','ok');
 await Future.delayed(const Duration(seconds:16));
 expect(outputs.length,25);
 expect(outputs.every((s)=>s.trim().isNotEmpty),true);
 },timeout:const Timeout(Duration(minutes:18)));
}),(m)=> '${m[2]} only after ${m[1]}.')];
 final mixed=await translateLocally([...alt,...alt2],lang,target);
 final outputs=mixed.take(25).toList();
 for(int j=25;j<50;j++)print('ALT2 $j ${mixed[j]}');
 save('translations.json',jsonEncode(outputs));
 for(int i=0;i<25;i++){
 print('TRANSLATED $i ${outputs[i]}');
 try{
 final done=await c.invokeMethod<String>('speak',{'language':lang=='en'?'en-US':'fa-IR','local':true,'text':sentences[i]}).timeout(const Duration(seconds:40));
 print('VOICE $i $done');
 }catch(e){print('SPEECHFAIL $i $e');}
 }
 save('ready','ok');
 await Future.delayed(const Duration(seconds:16));
 expect(outputs.length,25);
 expect(outputs.every((s)=>s.trim().isNotEmpty),true);
 },timeout:const Timeout(Duration(minutes:18)));
}