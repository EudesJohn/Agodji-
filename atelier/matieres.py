"""Dérivés des textures CC0 locales, sans modifier les sources."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import numpy as np

art=Path(__file__).parents[1]/'jeu/art'
ref=Path('D:/Jeux Benin/agojie-autonome/assets/pc_reference/textures')
rng=np.random.default_rng(1892)
def texture(path):
    return np.asarray(Image.open(path).convert('RGB').resize((1024,1024)),dtype='f')/255
def save(name,pixels):
    Image.fromarray(np.clip(pixels*255,0,255).astype('uint8')).save(art/(name+'.jpg'),quality=94)
def noise(n):
    a=rng.normal(size=(n,n)).astype('f')
    return np.asarray(Image.fromarray(np.pad(a,1,mode='wrap')).resize((1024+2048//n,)*2,Image.Resampling.BICUBIC))[1024//n:1024//n+1024,1024//n:1024//n+1024]
def normal(name,h):
    v=np.stack([np.roll(h,1,1)-np.roll(h,-1,1),np.roll(h,-1,0)-np.roll(h,1,0),np.ones_like(h)],2)
    save(name,.5+.5*v/np.linalg.norm(v,axis=2,keepdims=True))

dry=texture(next(ref.rglob('dry_ground_01_diff_2k.jpg'))).mean(2)
grain=texture(art/'solColor.jpg').mean(2)
argile=texture(art/'terreColor.jpg').mean(2)
relief=.25*noise(8)+.12*noise(32)+.07*noise(128)+.045*noise(512)
erosion=np.clip(.44+relief*2,0,1)
mur=.58+relief*.17+(dry-.5)*erosion*.42+(grain-.38)*.46+(argile-.49)*.8
save('laterite',mur[:,:,None]*[1.26,.78,.52])
normal('laterite_n',relief*.65+mur*1.4)
save('poussiere',(.53+(dry-.5)*.58+(grain-.38)*.19+relief*.14)[:,:,None]*[1.21,.91,.65])
save('usure',np.clip(.52+relief*.68,0,1))

# Carte du marché, 48 m de côté. Les bords des voies restent caillouteux.
y,x=np.mgrid[-24:24:1024j,-24:24:1024j]
sente=np.minimum(abs(x+1.1*np.sin(y*.38)),abs(y-5.6+.34*np.cos(x)))
mask=np.clip(1.45-sente*.39+relief*1.4,0,1)
ombre=np.ones_like(mask)
for cx,cz,w,d in [(-5,4,1.65,.66),(6,11,1.65,.66),(6,-9,1.65,.66)]+[(s*13,z,4,3) for s in [-1,1] for z in [-9,1,11]]+[(s*10.5,-13,8.6,.4) for s in [-1,1]]:
    dist=np.hypot(np.maximum(0,abs(x-cx)-w),np.maximum(0,abs(y-cz)-d))
    ombre*=1-.47*np.exp(-dist*2.9)
save('passage',np.stack([mask,ombre,np.clip(.56+relief*.44,0,1)],2))

# Tiges groupées en rangs, extrémités décalées et fibres claires.
paille=Image.new('L',(1024,1024),78)
draw=ImageDraw.Draw(paille)
for row in range(-1,5):
    for i in range(1850):
        u=rng.integers(1024)
        v=(row%4)*256+int(14*np.sin(u*np.pi/64))+rng.integers(-17,18)
        dx=rng.integers(-11,12)+int(9*np.sin(u*np.pi/32))
        lum=int(np.clip(rng.normal(158,26),70,224))
        for k in [-1024,0,1024]:
            for l in [-1024,0,1024]:
                a,b=u+k,v+l
                if -30<a<1054 and -365<b<1024:
                    draw.line((a,b,a+dx,b+337),lum//2,width=4)
                    draw.line((a,b,a+dx,b+321),lum,width=3)
p=np.asarray(paille,dtype='f')/255
save('chaume',(p*(.94+noise(32)*.045))[:,:,None]*[1.04,.81,.51])
normal('chaume_n',p*1.2)
