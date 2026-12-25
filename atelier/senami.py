"""Transfert du modèle local sur le squelette animé de la cour, en mètres."""
import json, struct, sys
from pathlib import Path
import numpy as np

work=Path(__file__).parent
art=work.parent/'jeu/art'

def read(path):
    b=path.read_bytes()
    n=struct.unpack_from('<I',b,12)[0]
    return json.loads(b[20:20+n]),bytearray(b[28+n:])

g,data=read(art/'female.glb')
adjovi='--adjovi' in sys.argv
model,raw=read(work/('silhouette_adjovi.glb' if adjovi else 'silhouette.glb'))
assert len(model['meshes'])==1 and len(model['meshes'][0]['primitives'])==1
prim=model['meshes'][0]['primitives'][0]
acc=model['accessors'][prim['attributes']['POSITION']]
view=model['bufferViews'][acc['bufferView']]
xyz=np.frombuffer(raw,'<f4',acc['count']*3,view.get('byteOffset',0)+acc.get('byteOffset',0)).reshape(-1,3)
x,h,z=xyz.T.copy()
h-=h.min()
r=abs(x)
def smooth(v,a,b):
    t=np.clip((v-a)/(b-a),0,1)
    return t*t*(3-2*t)

# Les épaules sont plus étroites et les pieds plus écartés que ceux du rig.
arm=smooth(r,.13,.22)*smooth(h,1.37,1.46)*(1-smooth(h,1.57,1.64))*smooth(z,-.15,-.07)
leg=(1-smooth(h,.76,1.02))*smooth(r,0,.115)
width=r-leg*np.interp(h,[0,.5,.86,1],[.116,.084,.024,0])
width+=arm*np.interp(r,[.12,.19,.365,.585,.72],[0,.01,.1,.154,.175])
xyz[:,0]=np.sign(x)*width
xyz[:,1]=np.interp(h,[0,.11,.55,1.,1.5,1.58,1.91],[0,.104,.532,.935,1.441,1.52,1.85])+arm*(r-.2)*.083
xyz[:,2]=z-arm*(.034+smooth(r,.47,.65)*.047)
if adjovi:
    arm=smooth(r,.115,.19)*smooth(h,1.30,1.36)*(1-smooth(h,1.49,1.55))
    width=r-leg*np.interp(h,[0,.48,.88,1],[.126,.088,.018,0])
    width+=arm*np.interp(r,[.115,.16,.36,.555,.705],[0,.032,.106,.184,.215])
    xyz[:,0]=np.sign(x)*width
    xyz[:,1]=np.interp(h,[0,.10,.54,.96,1.43,1.54,1.91],[0,.104,.532,.935,1.441,1.54,1.86])+arm*(r-.16)*.085
    xyz[:,2]=z-.029*arm
acc['min']=xyz.min(0).tolist()
acc['max']=xyz.max(0).tolist()
names=[g['nodes'][i]['name'] for i in g['skins'][0]['joints']]
weights=np.zeros((len(x),len(names)),np.float32)
def chain(mask,v,bones,limits):
    left=np.ones_like(v)
    for name,(a,b) in zip(bones,limits+[(100.,101.)]):
        next_weight=smooth(v,a,b)
        weights[:,names.index('DEF-'+name)]+=mask*(left-next_weight)
        left=next_weight

pelvis=(1-smooth(h,.88,1.08))*smooth(r,.005,.12)
for side,mask in [('.L',x>0),('.R',x<=0)]:
    chain(mask*arm,width,['upper_arm'+side,'forearm'+side,'hand'+side],[(.413,.515),(.704,.77)])
    chain(mask*pelvis,xyz[:,1],['foot'+side,'shin'+side,'thigh'+side,'hips'],[(.07,.13),(.46,.60),(.82,1.)])
chain(1-arm-pelvis,xyz[:,1],['hips','spine.001','spine.002','spine.003','neck','head'],[(.96,1.11),(1.11,1.24),(1.24,1.38),(1.46,1.52),(1.52,1.57)])
ids=np.argsort(-weights,axis=1)[:,:4].astype('u1')
w=np.take_along_axis(weights,ids,axis=1)
w/=w.sum(1,keepdims=True)
assert np.isfinite(w).all()
del xyz
for name,array,kind in [('JOINTS_0',ids,5121),('WEIGHTS_0',w,5126)]:
    prim['attributes'][name]=len(model['accessors'])
    model['accessors'].append(dict(bufferView=len(model['bufferViews']),count=len(w),type='VEC4',componentType=kind))
    model['bufferViews'].append(dict(buffer=0,byteOffset=len(raw),byteLength=array.nbytes,target=34962))
    raw.extend(array.tobytes())

# Conserver uniquement les pistes et matrices de la source animée.
lookup={}
def transfer(index):
    if index in lookup: return lookup[index]
    a=g['accessors'][index].copy()
    v=g['bufferViews'][a['bufferView']].copy()
    start=v.get('byteOffset',0)
    v['byteOffset']=len(raw)
    raw.extend(data[start:start+v['byteLength']])
    raw.extend(b'\0'*(-len(raw)%4))
    a['bufferView']=len(model['bufferViews'])
    model['bufferViews'].append(v)
    lookup[index]=len(model['accessors'])
    model['accessors'].append(a)
    return lookup[index]
for anim in g['animations']:
    for sampler in anim['samplers']:
        for k in ['input','output']: sampler[k]=transfer(sampler[k])
skin=g['skins'][0]
skin['inverseBindMatrices']=transfer(skin['inverseBindMatrices'])
for k in ['nodes','skins','scenes','scene','animations']: model[k]=g[k]
for node in model['nodes']:
    if 'mesh' in node: node['name']='Adjovi' if adjovi else 'Senami'
for i,image in enumerate(model['images']): image['name']='matiere_'+str(i)
model['buffers']=[dict(byteLength=len(raw))]
j=json.dumps(model,separators=(',',':')).encode()
j+=b' '*(-len(j)%4)
destination=art/('marchande.glb' if adjovi else 'senami.glb')
destination.write_bytes(struct.pack('<4sIII4s',b'glTF',2,len(j)+len(raw)+28,len(j),b'JSON')+j+struct.pack('<I4s',len(raw),b'BIN\0')+raw)
print(len(x),'sommets',acc['min'],acc['max'])
