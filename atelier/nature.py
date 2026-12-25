from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import subprocess,json,hashlib,zipfile,io,sys
from PIL import Image,ImageFilter,ImageEnhance
import numpy as np
root=Path(__file__).resolve().parents[1]
c=root/'atelier/cc0'
art=root/'jeu/art'
def fetch(url,file,md5=None):
    file.parent.mkdir(parents=True,exist_ok=True)
    if not file.exists() or (md5 and hashlib.md5(file.read_bytes()).hexdigest()!=md5):
        subprocess.run(['curl.exe','-fsSL','--max-time','90','--retry','1',url,'-o',file],check=True)
    if md5: assert hashlib.md5(file.read_bytes()).hexdigest()==md5
def model(name):
    folder=c/name
    fetch('https://api.polyhaven.com/files/'+name,folder/'notice.json')
    meta=json.loads((folder/'notice.json').read_bytes())['gltf']['1k']['gltf']
    for f,item in [(name+'.gltf',meta),*meta['include'].items()]:
        if '..' in f or f.startswith('/'): raise ValueError(f)
        fetch(item['url'],folder/f,item['md5'])
    print(name,'OK',flush=True)
def pas(name):
    url='https://raw.githubusercontent.com/luanti-org/minetest_game/master/mods/default/'
    fetch(url+'sounds/default_'+name+'.ogg',root/'jeu/sons'/(name+'.ogg'))
def skins():
    for file,key,name in [('hom','skin_male_african_middleage.png','male'),('fem','harvey_midtoned_female_diffuse.png','female')]:
        with zipfile.ZipFile(c/(file+'.zip')) as z:
            im=Image.open(io.BytesIO(z.read(next(s for s in z.namelist() if s.endswith(key))))).convert('RGB')
            im.thumbnail((2048,2048))
            im=im.filter(ImageFilter.UnsharpMask(2,90,4))
            im.save(c/(name+'.jpg'),quality=93)
            print(name,im.size,np.percentile(np.array(im),75,axis=(0,1)))
    im=Image.open(art/'solColor.jpg')
    im=ImageEnhance.Contrast(im).enhance(.52)
    im=ImageEnhance.Color(im).enhance(.67)
    im.save(art/'piste.jpg',quality=94)
if __name__=='__main__':
    with ThreadPoolExecutor(5) as pool:
        if 'pas' in sys.argv: list(pool.map(pas,[f'{t}_footstep.{i+1}' for t,n in [('dirt',2),('grass',3),('sand',3),('wood',2)] for i in range(n)]))
        if 'peau' in sys.argv: skins()
        if 'modeles' in sys.argv: list(pool.map(model,['grass_medium_01','wicker_basket_01','shrub_01','bananas','sweet_potato']))
