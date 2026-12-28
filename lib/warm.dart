import 'dart:typed_data';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'services/whisper.dart';
import 'dart:io';
import 'package:dio/dio.dart';
import 'services/bergamot/language_packs.dart';
import 'services/translation_sources.dart';
Future<void> main() async {
 WidgetsFlutterBinding.ensureInitialized();
 final ready=GlobalKey();
 runApp(SizedBox(key:ready));
 await WidgetsBinding.instance.endOfFrame;
 const audio=MethodChannel('ciyue/conversation');
 const dir='/data/data/org.eu.mumulhl.ciyue/files/model';
 final s=SpeechSession(loadLexicon:() async=>(await rootBundle.load('assets/third_party/hazm/words.gz')).buffer.asUint8List());
 try { final peers=await audio.invokeMapMethod('peerDevices'); print('Bluetooth paired count: ${peers?.length}'); }catch(e){print('BT error $e');}
 for(final lang in ['en','fa']){
 try{final t=await const GoogleFreeSource().translate(ready.currentContext!,text:lang=='en'?'Good morning':'صبح بخیر',sourceLanguage:lang,targetLanguage:lang=='en'?'fa':'en'); print('Google $lang ${t.text}');}catch(e){print('Online error $e');}
 }
 int passed=0;
 try {
 await installPairs(['fa-en','en-fa'],CancelToken(),(a,b){});
 print('PACK_READY');
 while(!File('$dir/../go').existsSync()){await Future.delayed(const Duration(milliseconds:250));}
 final clock=Stopwatch()..start();
 await s.preparePersian(dir);
 print('Cold prepare ${clock.elapsedMilliseconds} ms');
 for(final i in [0,1,0]){
 final sample=File('$dir/$i.raw').readAsBytesSync();
 clock.reset();
 final r=await s.decodeSpeech('$dir/en',Int16List.view(sample.buffer,sample.offsetInBytes,sample.length~/2),'fa',persianDir:dir);
 print('Shenava ${clock.elapsedMilliseconds} ms ${r.text}');
 }
 for(final lang in ['fa','en']){
 try{
 final fa=lang=='fa';
 print('MIC ${fa?'1':'en'}');
 Uint8List? data;
 try {data=await audio.invokeMethod<Uint8List>('capture').timeout(const Duration(seconds:30));}catch(e){print('MIC_FAILED $lang $e');data=File('$dir/${fa?1:"en"}.raw').readAsBytesSync();passed-=10;}
 final pcm=Int16List.view(Uint8List.fromList(data!).buffer);
 print('PCM ${pcm.length} peak ${pcm.fold<int>(0,(x,y)=>x>y.abs()?x:y.abs())}');
 final r=await s.decodeSpeech('$dir/en',pcm,lang,persianDir:dir);
 print('ASR $lang ${r.text}');
 if(r.text.isEmpty) throw StateError('empty');
 final translated=(await offlineSource.batch([r.text],lang,fa?'en':'fa')).single;
 print('Translation $translated');
 await audio.invokeMethod('speak',{'language':fa?'en-US':'fa-IR','text':translated,'local':true,'slow':false});
 print('SPOKEN $lang');passed++;
 }catch(e){print('ERROR $lang $e');}
 }
 }finally{await s.close();print(passed==2?'WARM PASS':'WARM FAIL');}
}