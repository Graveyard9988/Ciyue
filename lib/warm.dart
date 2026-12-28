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
 for(final (lang,input) in [('en','Good morning'),('fa','صبح بخیر'),('en','Where is the train station?'),('fa','ایستگاه قطار کجاست؟'),('en','I need two tickets.'),('fa','من دو بلیت می‌خواهم.')]){
 final target=ConversationPair.target(lang);
 for(final ai in [true]){
 try{
 final t=await engine.translate(text:input,from:lang,to:target,current:()=>true,
 standard:(q,f,t)async=>(await const GoogleFreeSource().translate(key.currentContext!,text:q,sourceLanguage:f,targetLanguage:t)).text,
 ai:ai?OllamaProvider(model:'qwen2.5:7b',apiUrl:'http://127.0.0.1:11434').request:null).timeout(const Duration(seconds:100));
 print('RESULT $ai $lang $input => $t');
 } catch(e){print('TRANSLATION ERROR $ai $lang $e');}
 }
 }
 print('ONLINE END');
 }
}
