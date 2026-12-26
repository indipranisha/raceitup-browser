"""Run with Blender 5.2 bpy or blender -b --python scripts/blender/models.py.
Game space is right, up, back. Author in metres and export glTF Y-up."""
import bpy, math, sys
from math import sin,cos,pi,tau
from mathutils import Vector
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'game/assets/coachwork'
OUT.mkdir(exist_ok=True)
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0

def export(path):
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_yup=True,export_cameras=False,export_lights=False,export_apply=True,export_materials='EXPORT')
def linear(v):
    return (v/255/12.92 if v<11 else ((v/255+.055)/1.055)**2.4)
def xyz(p): return (p[0],-p[2],p[1])

class Model:
    def __init__(self):
        self.v=[];self.faces=[];self.col=[];self.smooth=[]
    def add(self,v,faces,color,smooth=False):
        n=len(self.v)
        self.v.extend(xyz(p) for p in v)
        for f in faces:
            self.faces.append(tuple(i+n for i in f));self.col.append(color);self.smooth.append(smooth)
    def box(self,p,size,c,ang=0):
        a,b,d=[v*.5 for v in size];x,y,z=p
        v=[(x+i*cos(ang)+k*sin(ang),y+j,z-i*sin(ang)+k*cos(ang)) for i,k in [(-a,-d),(-a,d),(a,d),(a,-d)] for j in [-b,b]]
        self.add(v,[(0,6,4,2),(1,3,5,7)]+[(i,(i+2)%8,(i+3)%8,i+1) for i in range(0,8,2)],c)
    def bar(self,p,q,r,c,n=8,top=None):
        p,q=Vector(p),Vector(q)
        if (q-p).length<1e-6:return
        axis=(q-p).normalized();u=axis.orthogonal().normalized();v=axis.cross(u)
        pts=[pos+scale*(u*cos(tau*i/n)+v*sin(tau*i/n)) for pos,scale in [(p,r),(q,r if top is None else top)] for i in range(n)]
        self.add(pts,[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],c,n>=10)
        self.add(pts,[tuple(reversed(range(n))),tuple(range(n,n*2))],c)
    def turn(self,p,profile,c,n=48,axis=1):
        x,y,z=p
        pts=[]
        for h,r in profile:
            for j in range(n):
                a=j*tau/n
                pts.append((x+r*cos(a),y+h,z-r*sin(a)) if axis==1 else (x+h,y+r*cos(a),z+r*sin(a)))
        self.add(pts,[(k*n+j,k*n+(j+1)%n,(k+1)*n+(j+1)%n,(k+1)*n+j) for k in range(len(profile)-1) for j in range(n)],c,True)
    def build(self,name):
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata(self.v,[],self.faces)
        mats=list(dict.fromkeys(self.col))
        for code in mats:
            mat=bpy.data.materials.new(code)
            mat.diffuse_color=tuple(linear(v) for v in bytes.fromhex(code[:6]))+(1,)
            mat.metallic=.83 if code.endswith('m') else .0
            mat.roughness=.24 if code.endswith('m') else .68
            mat.use_nodes=True
            shader=mat.node_tree.nodes.get('Principled BSDF')
            shader.inputs['Base Color'].default_value=mat.diffuse_color
            shader.inputs['Metallic'].default_value=mat.metallic
            shader.inputs['Roughness'].default_value=mat.roughness
            mesh.materials.append(mat)
        for f,c,s in zip(mesh.polygons,self.col,self.smooth):
            f.material_index=mats.index(c);f.use_smooth=s
        mesh.update()
        obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj)
        return obj

def wheels(idx):
    m=Model();rubber='20232a';dark='252830m';alloy=['c9d3d9m','aab1bbm','9a9b99m','d2d8dcm','c1c6c7m'][idx]
    profile=[(-.36,.61),(-.38,.78),(-.35,.92),(-.30,.986)]
    for x in [-.195,-.066,.066,.195]:profile += [(x-.028,1),(x-.015,.966),(x+.015,.966),(x+.028,1)]
    profile += [(.30,.986),(.35,.92),(.38,.78),(.365,.66)]
    m.turn((0,0,0),profile,rubber,72,0)
    for sign in [-1,1]:
        for i in range(72):
            a=tau*i/72
            m.bar((.29*sign,.992*cos(a),.992*sin(a)),(.011*sign,.993*cos(a+.05),.993*sin(a+.05)),.009,'101218',4)
    m.turn((0,0,0),[(.34,.66),(.378,.684),(.411,.671),(.411,.61),(.37,.60),(.32,.60)],alloy,72,0)
    m.bar((-.35,0,0),(.262,0,0),.65,dark,64)
    m.bar((.264,0,0),(.29,0,0),.504,'65686cm',56)
    for i in range(30):
        a=tau*i/30
        for r in (.416,.464):
            m.bar((.29,r*cos(a),r*sin(a)),(.298,r*cos(a),r*sin(a)),.014,dark,6)
    count=[5,6,8,10,7][idx]
    for i in range(count):
        a=i*tau/count
        for side in [-1,1]:
            b=a+side*(.19 if idx<2 else .105)
            m.bar((.375,.127*cos(a),.127*sin(a)),(.383,.64*cos(b),.64*sin(b)),.056 if idx!=3 else .035,alloy,7,.029)
    m.bar((.294,0,0),(.414,0,0),.203,alloy,36)
    m.bar((.415,0,0),(.432,0,0),.102,dark,36)
    for i in range(5):
        a=tau*i/5
        m.bar((.414,.146*cos(a),.146*sin(a)),(.436,.146*cos(a),.146*sin(a)),.024,dark,6)
    m.build('Forged wheel')
    export(OUT/f'wheel{idx}.glb')

def fair_panels(mesh):
    """Fair welded scan triangles in object space. UV islands remain intact."""
    import numpy as np
    from mathutils.kdtree import KDTree
    mesh.update()
    n=len(mesh.vertices)
    pos=np.array([v.co[:] for v in mesh.vertices],dtype=float)
    faces=np.array([f.vertices[:] for f in mesh.polygons])
    def unit(v):
        return v/np.maximum(1e-12,np.linalg.norm(v,axis=1,keepdims=True))
    def normals():
        a,b,c=pos[faces].transpose(1,0,2)
        face=np.cross(b-a,c-a)
        total=np.zeros_like(pos)
        for corner in faces.T:
            np.add.at(total,corner,face)
        return unit(total)
    # Gather by physical distance, not edge count. The scan has irregular
    # sampling around the handles and windscreen and across UV seams.
    tree=KDTree(n)
    for i,p in enumerate(pos): tree.insert(p,i)
    tree.balance()
    row=[];col=[];dist=[]
    for i,p in enumerate(pos):
        for _,j,d in tree.find_range(p,.138):
            row.append(i);col.append(j);dist.append(d)
    row=np.array(row);col=np.array(col);dist=np.array(dist)
    def dot(a,b): return np.einsum('ij,ij->i',a,b)
    def weighted(values,w):
        return np.bincount(row,values*w,minlength=n)/np.bincount(row,w,minlength=n).clip(1e-9)
    # Only move along the normal. Reject differently oriented surfaces
    # and bound displacement to keep the arches and window trim in place.
    original=pos.copy()
    for _ in range(3):
        normal=normals()
        align=dot(normal[row],normal[col])
        delta=dot(pos[col]-pos[row],normal[row])
        weight=np.exp(-.5*((dist/.037)**2+(delta/.009)**2))*np.clip((align-.67)/.29,0,1)
        pos+=normal*(.48*weighted(delta,weight).clip(-.003,.003))[:,None]
    mesh.vertices.foreach_set('co',pos.astype(np.float32).ravel())
    mesh.update()
    # Bilateral normal filtering keeps crisp folds between broad panels.
    normal=normals()
    delta=dot(pos[col]-pos[row],normal[row])
    spatial=np.exp(-.5*((dist/.056)**2+(delta/.019)**2))
    for _ in range(3):
        align=dot(normal[row],normal[col])
        weight=spatial*np.clip((align-.72)/.24,0,1)
        normal=unit(np.stack([weighted(axis[col],weight) for axis in normal.T],axis=1))
    mesh.normals_split_custom_set_from_vertices(normal.tolist())
    print('Panel vertices',n,'max correction',np.max(np.linalg.norm(pos-original,axis=1)))

def body(i,path):
    reset()
    bpy.ops.import_scene.gltf(filepath=str(path),merge_vertices=False)
    shell=next(o for o in bpy.context.scene.objects if o.type=='MESH')
    bpy.context.view_layer.objects.active=shell
    shell.name='Body'
    import bmesh
    bm=bmesh.new()
    bm.from_mesh(shell.data)
    bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.00005)
    bm.to_mesh(shell.data)
    bm.free()
    for f in shell.data.polygons:f.use_smooth=True
    fair_panels(shell.data)
    export(ROOT/'art/coachwork'/path.name)
    shell.hide_set(True)
    reset()
    wheels(i)
    bpy.ops.import_scene.gltf(filepath=str(ROOT/'art/coachwork'/path.name))
    shell=next(o for o in bpy.context.scene.objects if o.name.startswith('Body'))
    # Keep the source assembly editable with scaled, positioned instances.
    wheel=bpy.data.objects['Forged wheel']
    w,h,l,front,rear,r=[(.893,1.57,2.04,-.586,.672,.342),(.985,1.85,2.29,-.61,.588,.411),(1.015,1.89,2.66,-.665,.563,.435),(.96,1.47,2.34,-.62,.553,.35),(.992,1.98,2.56,-.597,.578,.396)][i]
    shell.dimensions=(2*w*1.072,2*l,h)
    shell.rotation_euler.z=pi
    bpy.context.view_layer.update()
    shell.location=Vector((0,0,h*.5))-shell.matrix_world @ (sum((Vector(x) for x in shell.bound_box),Vector())/8)
    for side in (-1,1):
        for axle in (front,rear):
            obj=wheel.copy();bpy.context.collection.objects.link(obj)
            obj.scale=(r,)*3;obj.location=xyz((side*(w-.18),r,l*axle));obj.rotation_euler.z=pi if side<0 else 0
    bpy.data.objects.remove(wheel,do_unlink=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/f'art/coachwork/{path.stem}.blend'),compress=True)

if __name__=='__main__':
    (ROOT/'art/coachwork').mkdir(exist_ok=True)
    for i,name in enumerate(('hatchback-car','suv','pickup-truck','sedan-car','minivan')):
        body(i,ROOT/f'art/vehicles/blue-{name}.glb')
