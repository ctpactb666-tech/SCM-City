"""Reproducible, offline-at-runtime conversion of licensed glTF art for SCM City."""
from pathlib import Path
import hashlib, urllib.request, json, struct, os, concurrent.futures, time
import numpy as np
from scipy.spatial.transform import Rotation
root=Path(__file__).parent
src=Path(os.environ.get("SCM_ART_CACHE",root/".art-cache"))
out=root/"client/models"
out.mkdir(exist_ok=True)
src.mkdir(exist_ok=True)
sources={
    'flare': ('https://media.githubusercontent.com/media/TencentYoutuResearch/Palm-Applications/main/palm-racer/web/public/models/ferrari_laferrari.glb','ef5f91ca4dc540744d22b297cd91bd71981498a80df6e36a9fad5b1827092553'),
    'carlos_casual': ('https://raw.githubusercontent.com/memoriesrohit/avatar-studio/main/models/carlos_casual.glb','bcead6bb0a809852d237194a561a4586de44eae186ba7f602ffda8b5c94dc99b'),
    'james_formal': ('https://raw.githubusercontent.com/memoriesrohit/avatar-studio/main/models/james_formal.glb','fd83451d515bec36c37d708bda48ef794e0bc31e47dfe5d2769837e0df29c30e'),
    'hannah_casual': ('https://raw.githubusercontent.com/memoriesrohit/avatar-studio/main/models/hannah_casual.glb','e3e12496b3f50a45d67e36e0e20e5f3c8891249381f2905f0b3e0582af39fa69'),
    'mia_smart': ('https://raw.githubusercontent.com/memoriesrohit/avatar-studio/main/models/mia_smart.glb','3abfa3aa9916171b711fcef9012ecf849e9ee93e7cfa030eb669492f8a5cf674'),
    'defender': ('https://raw.githubusercontent.com/aditya-bansal-7/Land-Rover-Website-Reimagine/main/public/land_rover_defender_-_edition_grasmere_green%20%281%29.glb','ca88b503bd83acf64bc13f7ea929efc9f0c06d24ad80bcf6aa5c960f33a6814d'),
    'truck': ('https://raw.githubusercontent.com/vinayanand3/jeep-threejs-3d/main/rivian_r1t_2022_free.glb','2dd5716e71dadf9847747539caab78162a0974b4c947016d918bbf7c5968c8a8'),
    'coupe': ('https://raw.githubusercontent.com/lukaizj/car-mod-saas/main/public/models/bmw-m4.glb','913ac951ba2645777c91393b86aed2def2433a807e57e626b203908aa474b8fb'),
    'sport': ('https://raw.githubusercontent.com/aditya-bansal-7/Land-Rover-Website-Reimagine/main/public/models/range_rover_sport_2018.glb','30be280e7de7e31fcdc2489fc5ca211c6103a22b1a63c6ebe80e3260dcc80319'),
    'gt': ('https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/CarConcept/glTF-Binary/CarConcept.glb','c272098089d78c5cd9fd9f24ff50ee8acf8d932c55f2d55fc10adb6c8998966b'),
    'ethan_casual': ('https://raw.githubusercontent.com/memoriesrohit/avatar-studio/main/models/ethan_casual.glb','88b282a080bc1d35d17f9b428afdd14404abda84e0f651424db4fa7e1dbb6ce5'),
    'andre_casual': ('https://raw.githubusercontent.com/memoriesrohit/avatar-studio/main/models/andre_casual.glb','65c2dd49191505efe01546ff73dd98a0eada760059628612f1aa5e07785b2953'),
    'emma_casual': ('https://raw.githubusercontent.com/memoriesrohit/avatar-studio/main/models/emma_casual.glb','dc825893bdb47fa25fe3017ab0c923018b57003a7d734a5206366fb95036769a'),
    'leo_smart': ('https://raw.githubusercontent.com/memoriesrohit/avatar-studio/main/models/leo_smart.glb','1b2075abd34048d3f3d63427996e08b4ce27a7628170a87cc65d8530abf8f015'),
}
def load(p):
 b=open(p,'rb').read()
 n=struct.unpack_from('<I',b,12)[0]
 return json.loads(b[20:20+n]),b[28+n:]
def read(d,b,i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']]
 comp={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
 w={'SCALAR':1,'VEC3':3,'VEC2':2,'VEC4':4}[a['type']]
 return np.ndarray((a['count'],w),dtype=comp,buffer=b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',np.dtype(comp).itemsize*w),np.dtype(comp).itemsize))
def linear(d,b):
 def walk(i,parent,anc):
  node=d['nodes'][i];n=node.get('name','')
  m=np.eye(4);m[:3,:3]=Rotation.from_quat(node.get('rotation',[0,0,0,1])).as_matrix()@np.diag(node.get('scale',[1,1,1]));m[:3,3]=node.get('translation',[0,0,0])
  if 'matrix' in node:m=np.array(node['matrix']).reshape(4,4).T
  m=parent@m
  if 'mesh' in node:
   for q in d['meshes'][node['mesh']]['primitives']:
    P=read(d,b,q['attributes']['POSITION'])@m[:3,:3].T+m[:3,3]
    N=read(d,b,q['attributes']['NORMAL'])@np.linalg.inv(m[:3,:3])
    N/=np.maximum(np.linalg.norm(N,axis=1)[:,None],1e-10)
    I=read(d,b,q['indices']).reshape(-1,3)
    if np.linalg.det(m[:3,:3])<0:I=I[:,::-1]
    yield (node['mesh'],anc.split('/')[-1],n,q.get('material'),P,N,I)
  for c in node.get('children',[]):yield from walk(c,m,anc+'/'+n)
 for i in d['scenes'][0]['nodes']:yield from walk(i,np.eye(4),'')

def fetch(key):
 url,digest=sources[key]
 f=src/(key+".glb")
 for i in range(3):
  try:
   if not f.exists():
    with urllib.request.urlopen(url,timeout=90) as s:f.write_bytes(s.read())
   if hashlib.sha256(f.read_bytes()).hexdigest()!=digest:
    f.unlink()
    raise ValueError(f"{key} does not match pinned model")
   return f
  except Exception:
   if i==2:raise
   time.sleep(2**i)

def write(name,d,b):
 b+=b'\0'*(-len(b)%4)
 d['buffers']=[dict(byteLength=len(b))]
 js=json.dumps(d,separators=(',',':')).encode()
 js+=b' '*(-len(js)%4)
 (out/(name+'.glb')).write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(b),len(js),b'JSON')+js+struct.pack('<I4s',len(b),b'BIN\0')+b)
 print(name,len(b),flush=True)

def actor(name,hero):
 d,b=load(fetch(name))
 # Keep only game clips, split clothing and live skinning. The rig faces +Z.
 d['animations']=[a for a in d['animations'] if a['name'] in ['Idle','Walk']]
 for n in d['nodes']:
  if 'mesh' in n:
   if n['name'] not in (['Body','Hair','Skin_tee','Skin_shirt','Top_tee','Top_shirt','Trousers','Shoes'] if hero else ['Body','Hair','Outfit_original','Skin_original']):
    n.pop('mesh');n.pop('skin')
 for a in d['animations']:
  a['channels']=[c for c in a['channels'] if c['target']['path']!='weights']
 for m in d['meshes']:
  m.pop('extras',None);m.pop('weights',None)
  for p in m['primitives']:
   p.pop('targets',None)
   for key in ['COLOR_0','COLOR_1']:p['attributes'].pop(key,None)
 for m in d['materials']:
  if 'opacity' in m['name']:
   m.update(alphaMode='MASK',alphaCutoff=.41,doubleSided=True)
 for key in ['mesh','material','texture','image','accessor','bufferView']:
  ref=[]
  def add(parent,k):
   if k in parent:ref.append((parent,k))
  if key=='mesh':
   for i in d['nodes']:add(i,'mesh')
  if key=='material':
   for m in d['meshes']:
    for p in m['primitives']:add(p,'material')
  if key=='texture':
   for m in d['materials']:
    for o in [m,m.get('pbrMetallicRoughness',{})]:
     for k,v in o.items():
      if k.endswith('Texture'):add(v,'index')
  if key=='image':
   for t in d['textures']:
    add(t,'source')
    for ext in t.get('extensions',{}).values():add(ext,'source')
  if key=='accessor':
   for m in d['meshes']:
    for p in m['primitives']:
     add(p,'indices')
     for x in p['attributes']:add(p['attributes'],x)
   for s in d['skins']:add(s,'inverseBindMatrices')
   for a in d['animations']:
    for samp in a['samplers']:add(samp,'input');add(samp,'output')
  if key=='bufferView':
   for x in d['accessors']+d['images']:add(x,'bufferView')
  table=key+('es' if key=='mesh' else 's')
  indices=sorted(set(x[k] for x,k in ref))
  d[table]=[d[table][i] for i in indices]
  for x,k in ref:x[k]=indices.index(x[k])
 # Cap embedded avatar maps before Godot extracts them and builds mipmaps.
 from PIL import Image
 from io import BytesIO
 images={i['bufferView']:i for i in d['images']}
 body=bytearray()
 for idx,v in enumerate(d['bufferViews']):
  o=v.get('byteOffset',0)
  v['byteOffset']=len(body)
  content=b[o:o+v['byteLength']]
  if idx in images:
   with Image.open(BytesIO(content)) as im:
    if max(im.size)>1024:
     im.thumbnail((1024,1024),Image.Resampling.LANCZOS)
     stream=BytesIO()
     im.save(stream,format=im.format,quality=94,method=3)
     content=stream.getvalue()
     v['byteLength']=len(content)
  body.extend(content)
  body.extend(b'\0'*(-len(body)%4))
 write(name,d,body)

def car(name):
 import meshoptimizer as mo
 d0,b0=load(fetch(name))
 if name=="gt":
  for node in d0["nodes"]:
   if node.get("name","").startswith("WheelFront") and "children" in node:
    node["matrix"][:12]=[1,0,0,0,0,1,0,0,0,0,1,0]
 parts=list(linear(d0,b0))
 if name=='truck':parts=[q for q in parts if q[0] not in [12,13,14,15,28]]
 if name=='defender':parts=[q for q in parts if q[3]!=8 and q[0] not in range(140,143) and q[0] not in (144,145)]
 allpos=np.vstack([q[4] for q in parts])
 mid=(allpos.min(0)+allpos.max(0))/2;mid[1]=allpos[:,1].min()
 axis=0 if name=='sport' else 2
 scale={'coupe':4.76,'sport':4.86,'gt':4.62,'truck':5.46,'defender':4.98,'flare':4.71}[name]/np.ptp(allpos[:,axis])
 groups={t:{} for t in ['Shell','WheelFL','WheelFR','WheelRL','WheelRR']}
 for i,parent,_,k,p,n,f in parts:
  if name=='truck':
   wheel=i in (25,26,45,46)
   mat={1:'lamp',3:'lamp',4:'lamp',6:'paint',7:'chrome',9:'glass',12:'rim',13:'lens',17:'amber',24:'rear',28:'rear'}.get(k,'black')
  if name=='defender':
   wheel=i in (15,17,18,19,96,98,111,112,114,115,117,118)
   mat={0:'rear',3:'chrome',4:'rim',6:'lamp',7:'tyre',9:'paint',11:'glass',12:'rim',13:'amber'}.get(k,'black')
  if name=='coupe':
   if k in [8,20]:continue
   wheel=i in [28,29]
   mat={1:'grille',3:'chrome',7:'lens',10:'chrome',11:'rear',14:'lens',17:'paint',19:'glass',21:'lamp',22:'paint',23:'rear',25:'rear',26:'rim',27:'tyre'}.get(k,'black')
  if name=='sport':
   # Retain lamp covers and glazing as opaque tinted material
   if i in (3,8,14,12):
    x,y,z=p[f].mean(1).T
    # Delete modeled lettering, trim badges and grille emblem
    if i==8:f=f[~(((x<-2.23)&(y>1.22))|((x>2.26)&(y>1.026))|((x<-2.21)&(y>1.07)&(z>.06)))]
    if i==14:f=f[~((x>2.26)&(y>.85))]
    if i==3:f=f[~((x<-2.29)&(y>1.08)&(z>.09)&(z<.17)&(y<1.14))]
   wheel=i in (0,18,19,20)
   mat=['tyre','paint','black','glass','rear','chrome','grille','chrome','amber','grille','lamp','rear','rear','glass'][k]
  if name=='gt':
   if k==9 or i==22:continue
   wheel=k in (18,19,20,21)
   mat={1:'glass',5:'chrome',10:'paint',11:'paint',12:'amber',13:'rear',14:'lamp',15:'chrome',16:'rear',17:'rim',18:'tyre',19:'tyre',20:'chrome',21:'rim'}.get(k,'black')
  if name=='flare':
   if k in [5,14,40,46] or 41<=k<=44 or 47<=k<=52:continue
   wheel=i>=57
   if wheel:mat=['tyre','rim','chrome','rim','rim','black','rim'][(i-57)%7]
   elif 53<=i<=56:mat='rear'
   else:mat={2:'paint',3:'chrome',4:'rear',15:'lens',16:'rear',19:'rear',20:'chrome',24:'glass',25:'glass',27:'rear',28:'rear',29:'rear',36:'lamp',38:'chrome',45:'paint'}.get(k,'black')
  p=(p-mid)*scale
  if axis==0:p,n=p[:,[2,1,0]]*[1,1,-1],n[:,[2,1,0]]*[1,1,-1]
  elif name!='flare':p,n=p*[-1,1,-1],n*[-1,1,-1]
  if not len(f):continue
  if not wheel:groups['Shell'].setdefault(mat,[]).append((p,n,f));continue
  c=p[f].mean(1)
  for j,key in enumerate(list(groups)[1:]):
   mask=((c[:,2]>0)==(j>=2))&((c[:,0]>0)==(j%2==1))
   if not mask.any():continue
   if name=='truck':
    center=(p[f[mask]].reshape(-1,3).max(0)+p[f[mask]].reshape(-1,3).min(0))/2
    rubber=np.linalg.norm(c[:,1:]-center[1:],axis=1)>.32
    for m,w in [('rim',~rubber),('tyre',rubber)]:
     if (mask&w).any():groups[key].setdefault(m,[]).append((p,n,f[mask&w]))
   elif name=='sport':
    center=(p.max(0)+p.min(0))/2
    rubber=np.linalg.norm(c[:,1:]-center[1:],axis=1)>.296
    for m,w in [('rim',~rubber),('tyre',rubber)]:groups[key].setdefault(m,[]).append((p,n,f[mask&w]))
   else:groups[key].setdefault(mat,[]).append((p,n,f[mask]))
 for lod in (False,True):
  d=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[])],nodes=[],materials=[],meshes=[],accessors=[],bufferViews=[])
  b=bytearray()
  def accessor(a,pos=False):
   flat=a.ndim==1
   acc=dict(bufferView=len(d['bufferViews']),componentType=5125 if flat else 5126,count=len(a),type='SCALAR' if flat else 'VEC3')
   if pos:acc.update(min=a.min(0).tolist(),max=a.max(0).tolist())
   buf=a.astype('<u4' if flat else '<f4').tobytes()
   d['bufferViews'].append(dict(buffer=0,byteOffset=len(b),byteLength=len(buf)))
   b.extend(buf);d['accessors'].append(acc)
   return len(d['accessors'])-1
  for key,parts in groups.items():
   center=np.zeros(3)
   if key!='Shell':
    q=np.vstack([p[f.ravel()] for p,n,f in parts['tyre']])
    center=(q.max(0)+q.min(0))/2
   idx=len(d['nodes']);d['nodes'].append(dict(name=key,translation=center.tolist(),mesh=idx))
   d['scenes'][0]['nodes'].append(idx)
   prim=[]
   for m,pieces in parts.items():
    P=[];N=[];F=[];off=0
    for p,n,f in pieces:
     F.append(f.astype('uint32')+off);off+=len(p);P.append(p);N.append(n)
    v=np.ascontiguousarray(np.vstack(P)-center,dtype='float32')
    f=np.vstack(F).flatten();ns=np.vstack(N)
    count=int(len(f)*(.081 if lod else (.38 if name in ['sport','flare'] else .74)))//3*3
    if count>96:
     dst=np.empty_like(f)
     fn=mo.simplify_sloppy if lod else mo.simplify
     num=fn(dst,f,v,target_index_count=count,target_error=.024 if lod else .002)
     if num>0:f=dst[:num]
    used,ix=np.unique(f,return_inverse=True)
    tag=dict(name=m)
    if tag not in d['materials']:d['materials'].append(tag)
    prim.append(dict(attributes=dict(POSITION=accessor(v[used],True),NORMAL=accessor(ns[used])),indices=accessor(ix.flatten()),material=d['materials'].index(tag)))
   d['meshes'].append(dict(primitives=prim))
  write(name+('_road' if lod else ''),d,b)
if __name__=='__main__':
 with concurrent.futures.ThreadPoolExecutor(4) as pool:list(pool.map(fetch,sources))
 for name in sources:
  if name in ['coupe','sport','gt','defender','truck','flare']:car(name)
  else:actor(name,True)

# Frozen photographic maps. Runtime never requires network access.
def globe():
 maps={
 'earth-blue-marble.jpg': '228deba2e4b600146bdcb6cfa359b8ead6aacc2b1c13550a29cd82824cfa1c01',
 'earth-night.jpg': '355ab23dd1323315b393d7b91dd2d7ee223a1cbaaba2b48dc72ba90d371ced24',
 'clouds.png': '35c46d8b29651a99e482401f33ed752bf4625837435fb3a89bb0032f72b88a3a'}
 import subprocess
 from PIL import Image
 for name,digest in maps.items():
  url='https://raw.githubusercontent.com/'+('turban/webgl-earth/master/images/fair_clouds_4k.png' if name=='clouds.png' else 'vasturiano/three-globe/master/example/img/'+name)
  path=src/name
  if not path.exists():subprocess.run(['curl','-fsSL','--retry','3',url,'-o',str(path)],check=True)
  if hashlib.sha256(path.read_bytes()).hexdigest()!=digest:raise ValueError(name)
  Image.open(path).resize((1024,512),Image.Resampling.LANCZOS).save(out/name,quality=95)
if __name__=='__main__':globe()


# Racing car engine loops (CC0). Shape the spectrum for phone speakers.
def engines():
 from scipy.io import wavfile
 import subprocess
 samples={'loop_0.wav': '69d74b106509037ce547429e4c3f9ae906b0fffe88d0bb8b3b5a8b0cfc239048', 'loop_1_0.wav': '0bc6bf7e1ad33d347ed805b4f2b55d1f79e38f892006f98acbe85a3177ff77a2', 'loop_2_0.wav': 'e26bef6f1804670aba02b6b9a8c5485cf05a6a1e902a5a50c098230ace49967f', 'loop_3_0.wav': '015aee5cd2dec394b28ff0994360c780cfbe29c3cddfb16dba8df81b4a68eea2', 'loop_4_0.wav': 'fadf4420104d9273e6cc0a1c4583d863937af382382866251fc2b8dc005f9369', 'loop_5_0.wav': 'e0c65476764931770e46308dec744a196d8ecf996f8c7675f125805d28609b34'}
 for i,(name,digest) in enumerate(samples.items()):
  path=src/name
  if not path.exists():
   subprocess.run(['curl','-fsSL','--retry','3','https://raw.githubusercontent.com/yashimosh/border-run/main/public/sfx/engine/'+name,'-o',str(path)],check=True)
  if hashlib.sha256(path.read_bytes()).hexdigest()!=digest:raise ValueError(name)
  rate,x=wavfile.read(path)
  x=x.astype(float)/32768.
  freq=np.fft.rfftfreq(len(x),1/rate)
  eq=np.interp(freq,[0,20,45,95,160,370,750,1150,2650,5700,8700],[0,0,.24,.71,2.1,5,8,11,12,4,0])
  audio=np.fft.irfft(np.fft.rfft(x)*eq,n=len(x))
  audio=np.tanh(audio*(.25/np.std(audio)))
  seam=round(rate*.009)
  u=np.linspace(0,1,seam)
  audio[seam:2*seam]=audio[seam:2*seam]*u+audio[-seam:]*(1-u)
  audio=audio[seam:-seam]
  wavfile.write(out/('rpm%d.wav'%i),rate,(audio*30000).astype('<i2'))
 # EV: periodic tire wash, two motor harmonics and inverter sidebands.
 t=np.arange(rate*2)/rate
 spectrum=np.fft.rfft(np.random.default_rng(128).normal(size=len(t)))
 f=np.fft.rfftfreq(len(t),1/rate)
 wash=np.fft.irfft(spectrum*np.interp(f,[0,60,150,540,1250,3500],[0,.3,1,.28,.1,0]))
 ev=wash*.43+.046*np.sin(2*np.pi*226*t)+.026*np.sin(2*np.pi*453*t)+.01*np.sin(2*np.pi*906*t)
 wavfile.write(out/'rpm6.wav',rate,(np.tanh(ev)*30000).astype('<i2'))
if __name__=='__main__':engines()
