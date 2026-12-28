import 'dart:async';
import 'package:ciyue/src/generated/i18n/app_localizations.dart';
import 'package:ciyue/ui/pages/translate/proton_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

Future<void> main() async {
 WidgetsFlutterBinding.ensureInitialized();
 final nav=GlobalKey<NavigatorState>();
 final input=TextEditingController();
 final lang=ValueNotifier('en');
 final key=GlobalKey();
 runApp(MaterialApp(navigatorKey:nav,localizationsDelegates:const [AppLocalizations.delegate,...GlobalMaterialLocalizations.delegates],home:Scaffold(body:Center(child:ValueListenableBuilder<String>(valueListenable:lang,builder:(_,v,_)=>ProtonWebButton(input,v,v=='en'?'fa':'en',key:key))))));
 await WidgetsBinding.instance.endOfFrame;
 await Clipboard.setData(const ClipboardData(text:'Ciyue-unchanged'));
 for(final (from,phrase) in [('en','Good morning'),('fa','صبح بخیر')]){
   input.text=phrase;lang.value=from;
   await WidgetsBinding.instance.endOfFrame;
   await Future<void>.delayed(const Duration(seconds:1));
   final box=key.currentContext!.findRenderObject()! as RenderBox;
   final center=box.localToGlobal(box.size.center(Offset.zero))*View.of(key.currentContext!).devicePixelRatio;
   print('TAP $from ${center.dx.toInt()} ${center.dy.toInt()}');
   await Future<void>.delayed(const Duration(seconds:53));
   if(!nav.currentState!.canPop()){print('NO ROUTE');return;}
   nav.currentState!.pop();
   await Future<void>.delayed(const Duration(seconds:1));
   if((await Clipboard.getData(Clipboard.kTextPlain))?.text!='Ciyue-unchanged'){print('CLIPBOARD CHANGED');return;}
 }
 print('CLIPBOARD PASS');
}
