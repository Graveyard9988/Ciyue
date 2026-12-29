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
 await stageKhatkhan(dir,await fixture('k.zip'));
 final item=await StoreService.instance.importLocalOcrModelDirectory(dir,name:'Khatkhan K8',scripts:['persian']);
 await prefs.writeActiveModel(ScreenOcrModelSelection(id:item.itemId,name:'Khatkhan K8',directory:item.installDir,scripts:['persian']));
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
 final alt=input.replaceAll('بلکه بیشتر به یک','اما آن‌ها بیشتر شبیه یک').replaceAll('شباهت دارند تا به یک','هستند تا یک');
 final a=alt.replaceAll('جمعیت دوستانه','جمع دوستانه').replaceAll('هدف و مشی معین','هدف و روش مشخص');
 final outputs=await translateLocally([text,alt,a,a.replaceAll("اما آن‌ها","اما آنان").replaceAll("به معنای درست و صحیح آن","به معنای واقعی کلمه"),input],'fa','en');
 for(final v in outputs) print('ALT '+v.substring(0,225).replaceAll('\n','|'));
 print('BASE '+outputs.first.substring(0,200));
 final out=outputs.last.substring(0,outputs.last.indexOf(' ',160));
 print('NEW '+outputs.last.substring(0,300).replaceAll('\n','|'));
 print('TRANSLATION $out');
 expect(out,matches(RegExp('[A-Za-z]{3}')));
 await Future.delayed(const Duration(seconds:1));
 if(page.startsWith('0007')) continue;
 for(final cfg in ['70100','75110','80110','85110','90100','95100','90115','85120','85090','80085']){
 final done=await c.invokeMethod<String>('speak',{'language':'en-US','local':true,'text':cfg+out.split('friends').first+'friends.'});
 print('VOICE $done');
 expect(done,'done');await Future.delayed(const Duration(milliseconds:1400));}}
 },timeout:const Timeout(Duration(minutes:6)));
}
