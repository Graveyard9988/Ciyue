import 'dart:io';
import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'services/ai.dart';
import 'services/conversation_translation.dart';
import 'services/conversation.dart';
import 'services/translation_sources.dart';

Future<void> main() async {
 WidgetsFlutterBinding.ensureInitialized();
 final key=GlobalKey();
 runApp(SizedBox(key:key));
 await WidgetsBinding.instance.endOfFrame;
 const ch=MethodChannel('ciyue/conversation');
 final host=File('/data/data/org.eu.mumulhl.ciyue/files/host').existsSync();
 if(host){
 final engine=ConversationTranslation();
 for(final lang in ['fa','en']){
 final input=lang=='en'?'Good morning':'صبح بخیر';
 final target=ConversationPair.target(lang);
 for(final ai in [false,true]){
 try{
 final t=await engine.translate(text:input,from:lang,to:target,current:()=>true,
 standard:(q,f,t)async=>(await const GoogleFreeSource().translate(key.currentContext!,text:q,sourceLanguage:f,targetLanguage:t)).text,
 ai:ai?OllamaProvider(model:'qwen2.5:1.5b',apiUrl:'http://127.0.0.1:11434').request:null).timeout(const Duration(seconds:100));
 print('RESULT $ai $lang $t');
 } catch(e){print('TRANSLATION ERROR $ai $lang $e');}
 }
 }
 print('ONLINE END');
 }
 while(!File('/data/data/org.eu.mumulhl.ciyue/files/start').existsSync()){await Future.delayed(const Duration(seconds:1));}
 final peers=await ch.invokeMapMethod<String,String>('peerDevices');
 print('PEERS ${peers?.length}');
 if(peers==null||peers.length!=1)return; final remote=peers.keys.single;
 ch.setMethodCallHandler((call)async{
 if(call.method!='peer')return;
 print('BT ${call.arguments}');
 if(call.arguments=='connected')await ch.invokeMethod('peerSend',host?'fa:سلام':'en:Hello');
 });
 await ch.invokeMethod(host?'peerHost':'peerJoin',remote);
}
