from pathlib import Path
import subprocess, shutil, hashlib, concurrent.futures
from PIL import Image
root=Path(__file__).resolve().parents[1]
cache=root/'atelier'/'cc0'
cache.mkdir(exist_ok=True)
out=root/'jeu'/'art'
out.mkdir(parents=True,exist_ok=True)
base=Path('D:/Jeux Benin')
ual=base/'guerriere-abomey-3d/assets/animation_sources/quaternius_ual1_standard'
for f in ual.iterdir():
    if f.suffix!='.import': shutil.copy(f,cache)
def get(file):
    url='https://raw.githubusercontent.com/makehumancommunity/makehuman/master/makehuman/data/'+file
    dest=cache/Path(file).name
    if not dest.exists(): subprocess.run(['curl.exe','--retry','2','-fsSL',url,'-o',dest],check=True)
    assert b'CC0' in dest.read_bytes()[:800]
with concurrent.futures.ThreadPoolExecutor(4) as pool:
    list(pool.map(get,['3dobjs/base.obj']+['targets/macrodetails/african-'+s+'-young.target' for s in ['female','male']]))
for f in cache.iterdir(): print(f.name,hashlib.sha256(f.read_bytes()).hexdigest())
import numpy as np
ref=base/'agojie-autonome/assets/pc_reference'
shutil.copy(next(ref.rglob('kloofendal*hdr')),cache/'sky.hdr')
for key,suffix in [('diff','Color'),('nor_gl','NormalGL')]:
    Image.open(next(ref.rglob('red_dirt_mud_01_'+key+'*jpg'))).resize((1024,1024)).save(out/('sol'+suffix+'.jpg'),quality=90)
rng=np.random.default_rng(32)
y,x=np.indices((512,512))
for name in ['peau','coton','cheveux']:
    v=rng.normal(220,9,(512,512))
    if name=='coton':
        v+=12*np.sin(x*1.57)+10*np.cos(y*1.57)
        v[(x%64<5)|(x%64>60)]*=.45
        v[(x%64==11)|(x%64==53)]*=.6
    if name=='cheveux': v+=rng.normal(-50,44,(512,512))
    Image.fromarray(v.clip(0,255).astype('uint8')).convert('RGB').save(cache/(name+'.png'))
for name,key in [('terre','Clay005'),('bois','Wood059'),('toit','ThatchedRoof001A')]:
    for layer in ['Color','NormalGL']:
        f=next((base/'agojie-autonome/assets').rglob(key+'*_'+layer+'.jpg'),None)
        print(f)
        if f: Image.open(f).convert('RGB').resize((1024,1024)).save(out/(name+layer+'.jpg'),quality=88)
