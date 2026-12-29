import json,sys,hashlib,subprocess
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
src='https://huggingface.co/datasets/RezaRoustaei/khatkhan-open-test/resolve/916bd70049ad8b6ec3d3f125af1a648d9a347e64/'
def get(url,path):
 subprocess.run(['curl','-fsSL','--retry','4',url,'-o',path],check=True)
get(src+'manifest.jsonl','/tmp/m.jsonl')
d=Path('assets/packs')
pages={}
for line in open('/tmp/m.jsonl'):
 r=json.loads(line)
 if r['id'] not in 'ahzab-0012 ahzab-0029 asir-0036 asir-0086 azari-0012 azari-0030 chahar-maqaleh-0032 chahar-maqaleh-0074 charand-parand-0031 charand-parand-0078 se-qatre-khun-0039 se-qatre-khun-0097'.split():continue
 p=d/(r['id']+'.png')
 get(src+r['image'],p)
 assert hashlib.sha256(p.read_bytes()).hexdigest()==r['sha256']
 pages[p.name]=' '.join(r['units'])
assert len(pages)==12
json.dump(pages,open('/tmp/refs.json','w'))
lang=sys.argv[1]
cases=json.load(open('ci1001/cases.json'))
cases=cases[:25] if lang=='fa' else [x[::-1] for x in cases[25:]]
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',44)
for i,(s,t) in enumerate(cases):
 lines=['']
 for word in s.split():
  if font.getlength(lines[-1]+' '+word)>1330:lines.append('')
  lines[-1]=(lines[-1]+' '+word).strip()
 im=Image.new('RGB',(1410,80+80*len(lines)),'white')
 for j,l in enumerate(lines):ImageDraw.Draw(im).text((40,32+j*80),l,font=font,fill='black')
 im.save(d/f's{i}.png')
json.dump([lang,list(pages),cases],open(d/'cases.json','w'),ensure_ascii=False)
