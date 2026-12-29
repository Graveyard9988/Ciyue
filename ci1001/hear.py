import re,json,sys,unicodedata,wave
from pathlib import Path
from rapidfuzz.distance import Levenshtein as L
import numpy as np
lang='fa'
cases=json.load(open('assets/packs/cases.json'))[:25]
d=Path('results')
def norm(s):
 s=unicodedata.normalize('NFKC',s).lower().replace('ي','ی').replace('ك','ک').replace('‌','')
 return ' '.join(re.findall(r'\w+',s))
def metric(ref,hyp):
 a,b=norm(ref),norm(hyp)
 return [L.distance(a,b),len(a),L.distance(a.split(),b.split()),len(a.split())]
def total(label,rows):
 a,b,c,e=np.sum(rows,axis=0)
 print('TOTAL',label,len(rows),a,b,c,e,round(100*a/b,2),round(100*c/e,2))
from faster_whisper import WhisperModel
import subprocess
m=WhisperModel('small',device='cpu',compute_type='int8')
rows=[]
details=[]
for i,(ref,t) in enumerate(cases):
 j=i+1
 hz,fmt,ch=map(int,(d/f'{j}.meta').read_text().split())
 with wave.open(str(d/f'{i}.wav'),'wb') as f:
  f.setparams((ch,2,hz,0,'NONE','NONE'))
  f.writeframes((d/f'{j}.pcm').read_bytes())
 p=d/f'{i}.wav'
 hyp=''
 if p.exists():
  x=np.frombuffer(subprocess.check_output(['ffmpeg','-loglevel','error','-i',str(p),'-ar','16000','-ac','1','-f','f32le','-']),dtype='<f4')
  hyp=' '.join(s.text for s in m.transcribe(x,language=lang,condition_on_previous_text=False,temperature=0)[0])
 row=metric(ref,hyp)
 rows.append(row)
 details.append([ref,hyp,row])
 print('ASR',i,hyp,flush=True)
total('speech',rows)
json.dump(details,open(d/'speech.json','w'),ensure_ascii=False)
assert len(list(d.glob('*.wav')))==25
