import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
void main(){
 IntegrationTestWidgetsFlutterBinding.ensureInitialized();
 testWidgets('Givia real offline PCM', (tester)async{
 const c=MethodChannel('ciyue/conversation');
 expect(await c.invokeMethod('giviaState'),'missing');
 expect(await c.invokeMethod('pickImport',{'model':true}),true);
 expect(await c.invokeMethod('giviaImport'),'installed');
 print('MODEL VERIFIED');
 expect(await c.invokeMethod('pickImport',{'model':false}),true);
 final data=(await c.invokeMethod<Uint8List>('mediaPcm'))!;
 print('PCM ${data.length}');
 for(int i=0;i<2;i++){
 final t=Stopwatch()..start();
 final value=await c.invokeMethod<String>('giviaDecode',data);
 print('RESULT $i ${t.elapsedMilliseconds} $value');
 expect(value,contains('اعتماد'));
 }
 await c.invokeMethod('giviaClose');
 expect(await c.invokeMethod('giviaDelete'),'missing');
 },timeout:const Timeout(Duration(minutes:30)));
}