import 'dart:io';
import 'dart:typed_data';
import 'dart:ffi' as ffi;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ciyue/services/whisper.dart';
void main() async {
 WidgetsFlutterBinding.ensureInitialized();
 runApp(const SizedBox());
 await Future.delayed(const Duration(seconds:3));
 try{
 print('ABI ${ffi.Abi.current()}');
 const c=MethodChannel('ciyue/conversation');
 if(const int.fromEnvironment('API')==35){
 print(await c.invokeMethod('pickImport',{'model':true}));
 final state=await c.invokeMethod('giviaImport');
 print("PICKED $state");if(state!='installed')throw StateError("import");
 }
 final dir=await Directory.systemTemp.createTemp();
 Future<Uint8List> read(String f)async=>(await rootBundle.load('asrbench/$f')).buffer.asUint8List();
 for(final f in ['model.int8.onnx','tokens.txt']){
 await File('${dir.path}/$f').writeAsBytes(await read(f));
 }
 for(final mode in ['shenava']){
 final worker=LectureDecoder(dir.path,'fa',true);
 for(int i=0;i<2;i++){
 final data=await read('$i.pcm');
 print("START $mode $i");final t=Stopwatch()..start();
 final value=mode=='shenava'?await worker.decode(Int16List.view(data.buffer)):await c.invokeMethod<String>('giviaDecode',data);
 print('BENCH $mode $i ${data.length/32000} ${t.elapsedMilliseconds} $value');
 }
 worker.close();
 await c.invokeMethod('giviaClose');
 }
 print('ARM_PASS');
 }catch(e,s){print('ARM_FAIL $e $s');}
}