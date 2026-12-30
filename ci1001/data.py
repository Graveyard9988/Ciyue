import pathlib,tarfile,numpy as np,soundfile as sf
rows=[l.split('\t') for l in open('/tmp/test.tsv')]
seen=set()
with tarfile.open('/tmp/test.tar.gz') as t:
 files={pathlib.Path(m.name).name:m for m in t if m.isfile()}
 i=0
 for row in rows:
  if row[0] in seen or row[1] not in files:continue
  x,hz=sf.read(t.extractfile(files[row[1]]))
  if hz!=16000 or x.ndim!=1 or not 3<=len(x)/hz<=9:continue
  seen.add(row[0])
  print('REF',i,row[1],row[2])
  np.clip(x*32768,-32768,32767).astype('<i2').tofile('asrbench/%d.pcm'%i)
  i+=1
  if i==10:break
 assert i==10