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
    """Normalised rolling radius. Positive X is the outboard face."""
    m=Model()
    rubber,shadow,graphite,bright='191b20','0a0c10','444a53m','d5dde4m'
    alloy=['959eacm','808996m','717882m','aeb7c0m','9fa7acm'][idx]
    def lathe(profile,mat=graphite,n=64):
        m.turn((0,0,0),profile,mat,n,0)
    def polar(x,r,a):
        return (x,r*cos(a),r*sin(a))
    shoulder=[(.32,.971),(.35,.938),(.373,.866),(.381,.796),(.377,.754),(.36,.685)]
    profile=[(-x,r) for x,r in reversed(shoulder)]
    for x in [-.19,-.062,.062,.19]:
        profile += [(x-.028,.998),(x-.016,.963),(x+.016,.963),(x+.028,.998)]
    lathe(profile+shoulder,rubber,80)
    for x,r in [(.378,.833),(.377,.768),(.368,.892)]:
        lathe([(x,r+.008),(x+.005,r),(x,r-.007)],rubber)
    for side in (-1,1):
        for i in range(56):
            a=i*tau/56
            m.bar(polar(.31*side,.977,a),polar(.219*side,.998,a+.055),.009,shadow,4)
    lathe([(-.36,.686),(.364,.702),(.388,.72),(.39,.701),(.386,.653),(.349,.624),(-.35,.624)],graphite)
    lathe([(.376,.716),(.392,.715),(.397,.701),(.396,.688)],bright)
    m.bar((-.345,0,0),(.21,0,0),.635,shadow,48)
    m.bar((.222,0,0),(.25,0,0),.54,'888b90m',56)
    for r in (.342,.5,.53):
        lathe([(.25,r+.005),(.253,r),(.25,r-.005)])
    for i in range(22):
        for j in range(3):
            p=polar(.25,.39+j*.053,i*tau/22+j*.066)
            m.bar(p,(.255,*p[1:]),.014,shadow,6)
    m.bar((.25,0,0),(.284,0,0),.318,graphite,40)
    count=[5,5,6,7,5][idx]
    # Cast split spokes with recessed web, machined face and turned bevels.
    for i in range(count):
        a=i*tau/count
        for s in (-1,1):
            rows=[]
            for x,r,angle,width in [(.356,.15,.22,.228),(.379,.306,.137,.142),
                                   (.41,.46,.134,.091),(.405,.664,.254,.067),(.387,.702,.28,.063)]:
                b=a+s*angle*5/count+(.06 if idx in (1,4) else -.025)*(r-.15)*3
                rows.extend(polar(x+dx,r,b+k*width) for dx,k in
                            [(-.075,-1),(-.012,-1),(0,-.68),(0,.68),(-.012,1),(-.075,1)])
            for j,c in enumerate([graphite,alloy,bright,alloy,graphite,graphite]):
                m.add(rows,[(k+j,k+(j+1)%6,k+6+(j+1)%6,k+6+j) for k in range(0,24,6)],c,True)
    lathe([(.276,.2),(.365,.225),(.378,.203),(.38,.116),(.397,.105),(.4,.002)],alloy)
    m.bar((.395,0,0),(.408,0,0),.094,shadow,28)
    for i in range(5):
        p=polar(.378,.155,i*tau/5+.29)
        m.bar(p,(.386,*p[1:]),.043,shadow,12)
        m.bar(p,(.404,*p[1:]),.025,bright,6)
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
    # Two scales remove broad dents followed by small scan ripples. Only move
    # vertices on a common tangent plane. Preserve the edges of chrome trim.
    for span in (.057,.052,.046,.04,.034):
        normal=normals()
        align=dot(normal[row],normal[col])
        delta=dot(pos[col]-pos[row],normal[row])
        weight=np.exp(-.5*((dist/span)**2+(delta/.011)**2))*np.clip((align-.67)/.29,0,1)
        correction=.53*weighted(delta,weight).clip(-.003,.003)
        pos+=normal*correction[:,None]
    mesh.vertices.foreach_set('co',pos.astype(np.float32).ravel())
    mesh.update()
    # Bilateral normal filtering keeps crisp folds between broad panels.
    normal=normals()
    delta=dot(pos[col]-pos[row],normal[row])
    spatial=np.exp(-.5*((dist/.067)**2+(delta/.021)**2))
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
