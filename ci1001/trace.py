p='lib/services/bergamot/local_engine.dart'
s=open(p).read().replace('    onLoadStop:', '    onConsoleMessage: (_, m) => print("CONSOLE ${m.message}"),\n    onLoadStop:').replace('      final values = answer?.value;', '''      print("BRIDGE ${answer?.error} ${answer?.value.runtimeType} ${answer?.value}");
      final values = answer?.value;''').replace('return await window.runModel(source, target, sentences, files);','try {return await window.runModel(source, target, sentences, files);} catch(e){return String(e)+String(e.stack);}')
open(p,'w').write(s)
