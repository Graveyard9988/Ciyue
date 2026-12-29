p='lib/services/bergamot/local_engine.dart'
s=open(p).read().replace('    onLoadStop:', '    onConsoleMessage: (_, m) => print("CONSOLE ${m.message}"),\n    onLoadStop:').replace('      final values = answer?.value;', '''      print("BRIDGE ${answer?.error} ${answer?.value.runtimeType} ${answer?.value}");
      final values = answer?.value;''').replace('return await window.runModel(source, target, sentences, files);','try {return await window.runModel(source, target, sentences, files);} catch(e){return String(e)+String(e.stack);}')
open(p,'w').write(s)
s=open(p).read().replace('await response.addStream(assets[key]!.openRead());','''if (key == "translator-worker.js") {
            response.write((await assets[key]!.readAsString()).replaceFirst("message: error.message,", "message: String(error)+' '+String(error.stack),"));
          } else {
            
            await response.addStream(assets[key]!.openRead());
          }''')
open(p,'w').write(s)
p='lib/services/bergamot/bergamot_script.dart'
s=open(p).read().replace('Error(data.error.message)','Error(name+" "+JSON.stringify(data.error))')
open(p,'w').write(s)
p="lib/services/bergamot/local_engine.dart"
s=open(p).read().replace('          } else {\n            \n            await response.addStream','          } else {\n            await response.addStream')
open(p,"w").write(s)
s=open(p).read().replace('if (key == "translator-worker.js") {','if (key == "translator-worker.js") {').replace('.replaceFirst("message: error.message,"', '''.replaceFirst("workspace: 128", "workspace: 32").replaceFirst("message: error.message,"''')
open(p,'w').write(s)
p="lib/services/bergamot/bergamot_script.dart"
s=open(p).read().replace('cacheSize: 128','cacheSize: 0')
open(p,'w').write(s)
