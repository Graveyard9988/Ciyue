import sherpa_onnx as sh,numpy as np,time
for i in range(10):
 x=np.fromfile(f'asrbench/{i}.pcm',dtype='<i2').astype('float32')/32768
 t=time.monotonic()
 if i==0:r=sh.OfflineRecognizer.from_nemo_ctc(model='asrbench/model.int8.onnx',tokens='asrbench/tokens.txt',num_threads=2)
 s=r.create_stream()
 s.accept_waveform(16000,x)
 r.decode_stream(s)
 print('BENCH shenava',i,len(x)/16000,round((time.monotonic()-t)*1000),s.result.text)