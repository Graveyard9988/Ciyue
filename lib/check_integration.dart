import "dart:convert";
import "dart:io";

import "package:ciyue/services/bgl.dart";
import "package:dict_reader/dict_reader.dart";
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ciyue/services/full_text_index_store.dart';
Future<void> main() async {
 WidgetsFlutterBinding.ensureInitialized();
 runApp(const MaterialApp(home:Scaffold(body:Text('Ciyue smoke'))));
 const MethodChannel('org.eu.mumulhl.ciyue').setMethodCallHandler((call) async {print('PROBE ${call.method} ${call.arguments}');return null;});
 final docs=await getApplicationDocumentsDirectory();
 await File('${docs.path}/floating_window_mode').writeAsString('off');
 print('PROBE ready');
 await Future.delayed(const Duration(seconds:6));

    final dir = Directory.systemTemp.createTempSync();
    try {
      final source = File("${dir.path}/sample.bgl");
      final output = "${dir.path}/out";
      for (final unicode in [true, false]) {
        final body = unicode ? utf8.encode("سلام") : [0xd3, 0xe1, 0xc7, 0xe3];
        final record = [1, 97, 0, body.length, ...body, 1, 98];
        final extended = [
          0,
          0,
          0,
          0,
          1,
          99,
          0,
          0,
          0,
          1,
          0,
          0,
          0,
          1,
          100,
          0,
          0,
          0,
          body.length,
          ...body,
        ];
        source.writeAsBytesSync([
          18,
          52,
          0,
          2,
          0,
          7,
          0,
          ...gzip.encode([
            1,
            record.length,
            ...record,
            11,
            extended.length,
            ...extended,
            if (unicode) ...[0x83, 0, 17, 128, 0] else ...[0x73, 0, 27, 77],
          ]),
        ]);
        await convertBgl(source.path, output, "sample");
        final reader = StarDictReader("$output/glossary");
        try {
          await reader.init();
          for (final word in ["a", "b", "c", "d"]) {
            if((await reader.lookup(word)).single.content!="سلام") throw StateError(word);
          }
        } finally {
          await reader.close();
        }
        // Removing the registration can leave the converted files in place.
        if (unicode) {
          File("$output/glossary.idx").deleteSync();
        }
      }
      
print('PROBE Babylon OK');
final db=await FullTextIndexStore.openFile(File('${dir.path}/profile.db'));
await db.ensureDictionary(1,'sample');
for(int start=0;start<100000;start+=1000){
 await db.insertBatch(1,[for(int i=start;i<start+1000;i++) FullTextIndexRow(rowid:i+1,headword:i==0?'کتابخانه':'word$i',body:'')],start+1000);
}
await db.markComplete(1,100000);
for(int i=0;i<3;i++){
 final sw=Stopwatch()..start();
 final results=await db.searchFuzzyOne(1,'کتابحانه');
 if(!results.any((r)=>r.headword=='کتابخانه')) throw StateError('missing hit');
 print('PROBE 100k fuzzy ${sw.elapsedMilliseconds}ms');
}
print('PROBE done');
} finally {dir.deleteSync(recursive:true);}
}