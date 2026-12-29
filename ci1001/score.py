import re,json,sys,unicodedata,wave
from pathlib import Path
from rapidfuzz.distance import Levenshtein as L
import numpy as np
lang,pages,cases=json.load(open('assets/packs/cases.json'))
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
from sacrebleu.metrics import CHRF
refs=json.load(open('/tmp/refs.json'))
scores={}
for label,records in [('book',list(refs.items())),('sentence',[(f's{i}.png',x[0]) for i,x in enumerate(cases)])]:
 rows=[]
 for page,truth in records:
  out=(d/(page+'.txt')).read_text()
  row=metric(truth,out)
  scores[page]=row
  rows.append(row)
  print('PAGE',page,row)
 total(label,rows)
json.dump(scores,open(d/'ocr.json','w'))
outs=json.load(open(d/'translations.json'))
print('CHRF',CHRF(word_order=2).corpus_score(outs,[[x[1] for x in cases]]))
for i in range(25):
 p=d/f'{i}.pcm'
 if not p.exists():print('MISSING',i);continue
 hz,fmt,ch=map(int,(d/f'{i}.meta').read_text().split())
 assert fmt==2 and ch==1
 data=p.read_bytes()
 with wave.open(str(d/f'{i}.wav'),'wb') as f:
  f.setparams((ch,2,hz,0,'NONE','NONE'))
  f.writeframes(data)
print('WAV',len(list(d.glob('*.wav'))))
