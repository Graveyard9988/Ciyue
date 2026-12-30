import subprocess as s,re,time,xml.etree.ElementTree as ET
def adb(*args):return s.check_output(['adb','shell',*args],text=True)
def tap(n):
 x,y,r,b=map(int,re.findall(r'\d+',n.get('bounds')))
 adb('input','tap',str((x+r)//2),str((y+b)//2))
for name in ['givia.gguf','sample.wav','sample.wav']:
 for i in range(600):
  time.sleep(2)
  if 'documentsui' not in adb('dumpsys','window','windows').split('mCurrentFocus=')[-1][:180] and 'documentsui' not in adb('dumpsys','activity','activities').split('mResumedActivity:')[-1][:180]:
   if 'documentsui' not in adb('dumpsys','window','displays').split('mCurrentFocus=')[-1][:180]:continue
  try:
   adb('uiautomator','dump','/sdcard/p.xml')
   ns=list(ET.fromstring(adb('cat','/sdcard/p.xml')).iter('node'))
   print([n.get('text') for n in ns if n.get('text')][:16],flush=True)
   found=next((n for n in ns if name in n.get('text','')),None)
   if found is not None:
    tap(found);break
   for key in ['Downloads','Show roots','Open navigation drawer']:
    node=next((n for n in ns if key in [n.get('text'),n.get('content-desc')]),None)
    if node is not None:tap(node);break
  except Exception as e:print(e)
