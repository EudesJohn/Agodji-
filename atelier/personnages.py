import bpy, numpy as np, math, random, sys
from mathutils import Vector
from pathlib import Path
cache=Path(__file__).parent/'cc0'
out=cache.parents[1]/'jeu/art'
marchande='--adjovi' in sys.argv
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(next(cache.glob('*.gltf'))))
rig=bpy.data.objects['Rig']
bpy.data.objects.remove(bpy.data.objects['Mannequin'],do_unlink=True)
rig.animation_data_clear()
clips='Idle_Loop Idle_Talking_Loop Walk_Loop Jog_Fwd_Loop Sprint_Loop Punch_Jab Punch_Cross Punch_Enter Sword_Idle Sword_Attack Hit_Chest Roll Death01 Interact PickUp_Table Jump_Loop Fixing_Kneeling'.split()
for a in list(bpy.data.actions):
    if a.name not in clips: bpy.data.actions.remove(a)
    else:
        a.use_fake_user=True
        tr=rig.animation_data_create().nla_tracks.new()
        tr.name=a.name
        tr.strips.new(a.name,0,a)
        tr.mute=True
rig.data.pose_position='REST'
raw=(cache/'base.obj').read_text().splitlines()
base=np.array([l.split()[1:] for l in raw if l.startswith('v ')],float)
uvs=[tuple(map(float,l.split()[1:3])) for l in raw if l.startswith('vt ')]
body_uv=[[uvs[int(w.split('/')[1])-1] for w in l.split()[1:]] for l in (cache/'base.obj').read_text().split('g body\n')[1].split('\ng ')[0].splitlines() if l.startswith('f ')]
groups={}
for line in raw:
    if line.startswith('g '): group=groups.setdefault(line.split()[1],[])
    if line.startswith('f '): group.append([int(w.split('/')[0])-1 for w in line.split()[1:]])
def material(name,tex,color):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    tree=m.node_tree
    shader=tree.nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value=.76
    img=tree.nodes.new('ShaderNodeTexImage')
    img.image=bpy.data.images.load(str(cache/(tex+('.jpg' if tex in ('female','male') else '.png'))),check_existing=True)
    tree.links.new(img.outputs[0],shader.inputs[0])
    return m
mats=[material(n,t,None) for n,t in [('Derme','peau'),('Tunique','coton'),('Pagne','coton'),('Ceinture','coton'),('Tresses','cheveux'),('Oeil','peau'),('Iris','cheveux'),('Bord','coton'),('Levres','peau')]]
def solid_material(name,color,roughness):
    m=bpy.data.materials.new(name);m.use_nodes=True
    shader=m.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value=(*color,1)
    shader.inputs['Roughness'].default_value=roughness
    return m
mats[5]=solid_material('Sclère ivoire',(.68,.56,.43),.48)
mats[6]=solid_material('Iris brun profond',(.11,.044,.023),.42)
def blend(x): return min(1,max(0,x))
def build(sex):
    mats[0]=material('Derme_'+sex,sex,None)
    xyz=base.copy()
    target=np.loadtxt(cache/f'african-{sex}-young.target')
    xyz[target[:,0].astype(int)]+=target[:,1:]
    if sex=='male':
        xyz[:,1]=np.interp(xyz[:,1],[-8.3,-7.43,-2.68,1.51,6.34,7.43,8.86,10.01],[-8.3,-7.48,-3.52,.36,5.06,5.93,7.44,8.49])
        xyz[:,0]*=np.interp(xyz[:,1],[-8,-3,1,5,6],[.81,.89,.94,.9,1])
        xyz[:,2]-=np.interp(xyz[:,1],[-7,1,5,7],[-.1,-.13,-.04,.21])
    joints={k[6:]:xyz[np.unique(v)].mean(0) for k,v in groups.items() if k.startswith('joint-')}
    shoulder,elbow,hand=[Vector(joints['l-'+k]) for k in ['shoulder','elbow','hand']]
    rots=[(b-a).rotation_difference(Vector((1,0,0))) for a,b in [(shoulder,elbow),(elbow,hand)]]
    def fit(pt):
        x,h,d=pt
        sign=1 if x>0 else -1
        side='.L' if x>0 else '.R'
        x=abs(x)
        ht=np.interp(h,[joints[k][1] for k in ('ground','l-ankle','l-knee','l-upper-leg','l-shoulder','neck','head-2')],[0,.103,.53,.93,1.44,1.49,1.786])
        dep=(.23-d)*.108
        wide=x*.106
        if h<.9:
            wide-=np.interp(h,[-7.5,-3.5,.36],[.092,.055,.012])*blend(x/.85)*blend((.9-h)/1.2)
            dep+=np.interp(h,[-7.5,-3.5,.36],[.042,.034,.012])
        arm=blend((x-(1.34+max(0,4.5-h)*.39))/.64) if h>0 and h<5.7 else 0
        if arm>0:
            v=Vector((x,h,d))
            a=rots[0]@(v-shoulder)
            b=rots[1]@(v-elbow)
            t=blend(.5+(v-elbow).dot((hand-shoulder).normalized())*.95)
            wide=(1-arm)*wide+arm*((.19+.112*a.x)*(1-t)+(.466+.119*b.x)*t)
            ht=(1-arm)*ht+arm*(1.441+.106*(a.y*(1-t)+b.y*t))
            dep=(1-arm)*dep+arm*(.045-.106*(a.z*(1-t)+b.z*t))
        if ht>1.52: dep+=.018
        if sex=='male' and ht>1.52: dep-=.008
        if arm>.25:
            bones=['spine.003','upper_arm'+side,'forearm'+side,'hand'+side]
            levels=[.18,.466,.74]; val=wide; widths=[.12,.09,.07]
        elif ht<.97:
            bones=['foot'+side,'shin'+side,'thigh'+side,'hips']; levels=[.104,.532,.882]; widths=[.06,.092,.15]; val=ht
        else:
            bones=['hips','spine.001','spine.002','spine.003','neck','head']; levels=[1.05,1.17,1.307,1.49,1.54]; widths=[.12,.12,.12,.055,.04]; val=ht
        weights={}; last=1
        for name,level,w in zip(bones,levels,widths):
            f=blend((val-level)/w+.5)
            if last>f: weights[name]=last-f
            last=f
        if last: weights[bones[-1]]=last
        return (wide*sign,dep,ht),weights
    verts=[]; faces=[]; materials=[]; weights=[]; coords=[]; skin_uv={}
    def add(p,w,uv):
        verts.append(p); weights.append(w); coords.append(uv)
        return len(verts)-1
    def face(f,m): faces.append(f); materials.append(m)
    random.seed(43)
    for group in ['body','helper-tights']:
        lookup={}
        for ni,poly in enumerate(groups[group]):
            x,h,d=xyz[poly].mean(0); x=abs(x)
            if group=='body':
                if h<5.55 and h>-2.4 and x<2.22: continue
                mat=0
                skin_uv[len(faces)]=body_uv[ni]
            else:
                if h>5.94 or h< -3.05 or x>2.76: continue
                mat=1 if h>1.45 else 2
                if 1.15<h<1.9: mat=3
                if h< -2.72 or x>2.54 or h>5.78: mat=7
            ids=[]
            for i in poly:
                if i not in lookup:
                    p,w=fit(xyz[i]); a,b,z=p
                    if group!='body':
                        r=.014+.006*math.sin(95*a+8*z)+.004*math.sin(158*b+7*z)
                        if abs(a)>.212 and z>1.28:
                            z=1.441+(z-1.441)*1.18
                            a=math.copysign(.302+.008*math.sin(z*21),a) if abs(a)>.281 else a
                        if z<.91: a+=(a-math.copysign(.09,a))*.13
                        else: a*=1.04
                        b+=(r+.009)*math.tanh(b*27)
                        if .85<z<1.09:
                            a*=.96; b*=.9
                        if .91<z<1.37: b=.83*b+.17*.145*math.tanh(b*24)
                    lookup[i]=add((a,b,z),w,(a*1.8+b*.55,z*2.5+b))
                ids.append(lookup[i])
            face(ids,mat)
    def oval(c,r,mat,n=12,k=8,weight='head',tilt=0):
        start=len(verts)
        for j in range(k+1):
            lat=(3.06 if marchande else 3.139)*(j/k-.5)
            for i in range(n):
                lon=math.tau*i/n
                a,b=math.cos(lat)*math.cos(lon),math.cos(lat)*math.sin(lon)
                add((c[0]+r[0]*a,c[1]+r[1]*b,c[2]+r[2]*math.sin(lat)+tilt*a),{weight:1},(a,b+math.sin(lat)))
                if j:
                    q=start+j*n+i; t=start+j*n+(i+1)%n
                    face([q-n,t-n,t,q],mat)
    # Use the deformed MakeHuman eye envelope. The lid joints are control
    # handles outside the face. Let the eyelid mesh occlude the globe.
    for s in [-1,1]:
        helper='helper-l-eye' if s>0 else 'helper-r-eye'
        points=np.array([fit(xyz[i])[0] for i in np.unique(groups[helper])])
        x,y,z=points.mean(0)
        if sex=='male': z-=.002
        front=points[:,1].min()
        oval((x,y,z),(.016,y-front,.016),5,32,20)
        oval((x,front+.001,z+.0005),(.006,.00155,.006),6,24,14)
        oval((x-.0016,front-.0005,z+.002),(.00067,.00025,.00062),5,10,6)
        oval((s*.078,.003,1.615),(.006,.006,.012),7)
    oval((0,.013,1.713),(.091,.107,.087),4,24,14)
    for i in range(22 if sex=='female' else 0):
        a=i*math.tau/22
        for j in range(10):
            b=j*.14
            oval((.086*math.cos(a)*math.cos(b),.014+.102*math.sin(a)*math.cos(b)+b*.015,1.708+.087*math.sin(b)-.04*math.sin(a)**2*max(0,math.sin(a))*(1-b)),(.011,.013,.013),4,7,5)
    if sex=='female':
        oval((0,.091,1.757),(.066,.061,.062),4,20,12)
        for i in range(54):
            a=i*2.4
            b=math.asin((i/54-.5)*2)
            oval((.059*math.cos(a)*math.cos(b),.091+.054*math.sin(a)*math.cos(b),1.757+.057*math.sin(b)),(.014,.015,.014),4,9,6)
        oval((0,.017,1.716),(.102,.122,.018),3,36,8,tilt=.009)
    else:
        oval((0,.028,1.693),(.091,.107,.071),4,24,14)
    # Draped waist and tunic hem, skinned with the pelvis.
    for j in range(19):
        t=j/18
        z=.919+.173*t
        rx=.228-.043*t; ry=.198-.03*t
        if marchande: rx-=.032; ry-=.025
        for i in range(96):
            a=math.tau*i/96
            r=1+.019*math.sin(7*a+t*4)+.013*math.sin(19*a+t)+.016*math.sin(t*26+math.sin(3*a)*2)
            fold=.016*math.sin(a+.5)+.012*math.sin(2*a+1.3)+.006*math.sin(7*a)*(1-t)
            q=add((r*rx*math.cos(a),r*ry*math.sin(a),z+fold),{'hips':1-t*.45,'spine.001':t*.45},(i/96,t))
            if j:
                nxt=q+1 if i<95 else q-95
                face([q-96,nxt-96,nxt,q],7 if j==2 else 3)
    if sex=='female' and not marchande:
        for j in range(22):
            t=j/21
            for i in range(12):
                v=i/11
                q=add((-.14-.051*t+.071*v,-.112-.044*t+.01*math.sin(v*11+t*2)-.041*v,1.031-.309*t+.031*v),{'hips':1-t*.72,'thigh.R':t*.72},(v,t))
                if i*j: face([q-13,q-12,q,q-1],7 if j==20 else 3)
    if marchande:
        # Le bas du pagne accompagne chaque cuisse, le pan central partage les poids.
        for j in range(37):
            t=j/36
            for i in range(97):
                a=math.tau*i/96
                c,s=math.cos(a),math.sin(a)
                plis=.014*math.sin(12*a+2*t)+.006*math.sin(23*a-3*t)
                r=.226+.072*t+.022*math.sin(t*math.pi)+plis
                h=1.02-.67*t+.024*math.sin(a*3+t)*t
                part=blend(t*1.64)*.82
                gauche=blend(.5+c*1.36)
                w={'hips':1-part,'thigh.L':part*gauche,'thigh.R':part*(1-gauche)}
                q=add((r*c,(.19+.026*t+plis)*s,h),w,(i/96,t))
                if i*j: face([q-98,q-1,q,q-97],7 if j in (5,31,34,36) else 2)
        for k in range(5):
            oval((0,.024+.009*k,1.713+.025*k),(.114-.005*k,.142-.006*k,.043),3 if k%2==0 else 2,48,12,tilt=(-1)**k*.025)
        for i in range(4):
            oval((.067+.016*i,.002,1.812+.009*i),(.042,.062,.038),3 if i%2 else 2,20,10,tilt=.026)
        for i in range(21):
            a=math.pi*i/20
            oval((.095*math.cos(a),-.02-.123*math.sin(a),1.478-.061*math.sin(a)),(.009,.01,.009),7,10,6,'spine.003')
        sex='adjovi'
    mesh=bpy.data.meshes.new(sex);mesh.from_pydata(verts,[],faces);mesh.update()
    obj=bpy.data.objects.new(sex,mesh);bpy.context.collection.objects.link(obj)
    obj.parent=rig;obj.modifiers.new('Peau','ARMATURE').object=rig
    for m in mats: mesh.materials.append(m)
    uv=mesh.uv_layers.new()
    for p,m in zip(mesh.polygons,materials):
        p.use_smooth=True;p.material_index=m
        for j,li in enumerate(p.loop_indices): uv.data[li].uv=skin_uv[p.index][j] if p.index in skin_uv else coords[mesh.loops[li].vertex_index]
    vg={b.name[4:]:obj.vertex_groups.new(name=b.name) for b in rig.data.bones if b.name.startswith('DEF-')}
    for i,ws in enumerate(weights):
        for b,v in ws.items(): vg[b].add([i],v,'REPLACE')
    return obj
models=[build('female')] if marchande else [build(s) for s in ['female','male']]
rig.data.pose_position='POSE'
for model in models:
    bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);model.select_set(True)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.export_scene.gltf(filepath=str(out/(model.name+'.glb')),use_selection=True,export_animation_mode='ACTIONS',export_rest_position_armature=True,export_force_sampling=True,export_frame_range=False,export_optimize_animation_size=True)
    model.hide_set(True)
models[0].hide_set(False)
bpy.context.preferences.filepaths.save_version=0
if not marchande: bpy.ops.wm.save_as_mainfile(filepath=str(cache.parent/'Atelier.blend'))
