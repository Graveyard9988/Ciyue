import 'dart:io';
import 'dart:typed_data';
import 'dart:ffi' as ffi;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ciyue/services/whisper.dart';
void main(){
 IntegrationTestWidgetsFlutterBinding.ensureInitialized();
 testWidgets('paired ASR', (tester)async{
 print('ABI ${ffi.Abi.current()}');
 const c=MethodChannel('ciyue/conversation');
 expect(await c.invokeMethod('pickImport',{'model':true}),true);
 expect(await c.invokeMethod('giviaImport'),'installed');
 final dir=await Directory.systemTemp.createTemp();
 Future<Uint8List> read(String f)async=>(await rootBundle.load('asrbench/$f')).buffer.asUint8List();
 for(final f in ['model.int8.onnx','tokens.txt']){
 await File('${dir.path}/$f').writeAsBytes(await read(f));
 }
 for(final mode in ['shenava','givia']){
 final worker=LectureDecoder(dir.path,'fa',true);
 for(int i=0;i<10;i++){
 final data=await read('$i.pcm');
 final t=Stopwatch()..start();
 final value=mode=='shenava'?await worker.decode(Int16List.view(data.buffer)):await c.invokeMethod<String>('giviaDecode',data);
 print('BENCH $mode $i ${data.length/32000} ${t.elapsedMilliseconds} $value');
 }
 worker.close();
 await c.invokeMethod('giviaClose');
 }
 },timeout:const Timeout(Duration(minutes:60)));
}