"""Original low-poly coachwork. Run with Blender's bpy Python from this folder.
Coordinates are metres, with forward at negative Z. The editable Blender
assemblies retain materials and wheels. The game reads the surface ID in UV.x.
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from models import Model, ROOT, reset, bpy, xyz, sin, cos, pi, tau
import bmesh

PAINT,DARK,GLASS,SILVER,LED,RED,ACCENT,AMBER = [
    '176be3m','151a24','254861m','c2d1dam','effcff','e11932','ffc232','ff7c20']
CODES=[PAINT,DARK,GLASS,SILVER,LED,RED,ACCENT,AMBER]
# length, half width, height, front/rear contacts and radius
SPECS={
    'gt':(4.58,1.00,1.29,-1.39,1.35,.349),
    'formula':(5.32,1.01,1.10,-1.68,1.56,.365),
    'scala':(4.425,.85,1.505,-1.31,1.29,.312),
    'creta':(4.30,.895,1.635,-1.32,1.29,.345)
}

def loft(sections,mat=PAINT,power=.48,offset=0):
    # Sweep rounded superellipses. Sharper shoulders for the greenhouse.
    n=40
    vertices=[]
    def signed(v): return (1 if v>=0 else -1)*abs(v)**power
    for z,w,bottom,top,taper in sections:
        for i in range(n):
            a=i*tau/n
            t=.5+.5*signed(sin(a))
            vertices.append((offset+w*signed(cos(a))*(1-t*taper),bottom+t*(top-bottom),z))
    faces=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(len(sections)-1) for j in range(n)]
    # Give Blender closed volumes for consistent winding and flat end caps.
    faces.extend([tuple(reversed(range(n))),tuple(range(len(vertices)-n,len(vertices)))])
    m.add(vertices,faces,mat,True)
    m.smooth[-2:]=[False,False]

def strip(points,r,c):
    for a,b in zip(points,points[1:]):m.bar(a,b,r,c,12)

def blade(x,w,z,depth,y,rise,mat):
    # Rounded leading edge and tapered trailing edge with increasing incidence.
    loft([(z+depth*t,w*k,y+rise*t*t-h,y+rise*t*t+h,0)
          for t,k,h in [(0,.945,.002),(.08,.973,.015),(.28,.994,.022),
                        (.64,1,.016),(.96,1,.007),(1,.996,.003)]],mat,.42,x)

def light_pocket(s,tail=False):
    # Curved inset lens with return into the fender, machined bezel and light pipes.
    def point(t,u,d):
        x=.414+.505*t
        z=length*.5+.036-.048*t*t-.199*t**5
        h=(.671+.028*t if tail else .555+.118*t)+u*(.062-.029*t)
        return (s*x,h,(1 if tail else -1)*(z+d))
    for scale,depth,mat in [(1,.002,SILVER),(.89,.011,DARK)]:
        rows=[]
        for i in range(21):
            t=i/20
            k=(1-(2*t-1)**8)**.5
            rows.extend(point(t,scale*k*cos(a*tau/16),depth+k*(.031*sin(a*tau/16)-.012)) for a in range(16))
        m.add(rows,[(j*16+i,j*16+(i+1)%16,(j+1)*16+(i+1)%16,(j+1)*16+i)
                    for j in range(20) for i in range(16)],mat,True)
    for u in (-.65,.64):
        strip([point(i/20,u,.029) for i in range(2,19)],.007,RED if tail else LED)
    for i in range(4):
        t=.19+.14*i
        m.bar(point(t,0,.019),point(t,0,.038),.028-.009*t,SILVER,16)
        m.bar(point(t,0,.038),point(t,0,.041),.022-.009*t,RED if tail else GLASS,16)

def road_car(style):
    suv=style=='creta'
    gt=style=='gt'
    half=length/2
    bottom=.12 if gt else (.19 if suv else .155)
    belt=1.055 if suv else (.842 if gt else .938)
    crown=height-.06 if suv else height
    loft([(z*half,w*k,bottom+b,belt*t,.043) for z,k,b,t in [
        (-1,.79,.067,.773),(-.984,.89,.021,.786),(-.942,.977,0,.84),
        (-.83,1,0,.928),(-.69,1.016,0,.975),(-.51,1.01,0,1),
        (-.36,1.0,0,1.01),(-.14,.996,0,1.008),(.27,1,0,1.03),(.48,1.012,0,1.04),
        (.67,1.02,0,1.054),(.87,1,0,1.05),(.96,.964,.014,1.01),(.994,.89,.044,.957),(1,.793,.063,.94)]],power=.37)
    # Windshield rake, rear deck, pillars and cant rails vary by design.
    front=-1.04 if suv else (-1.19 if gt else -1.03)
    a=-.46 if suv else (-.24 if gt else -.34)
    b=1.48 if suv else (.58 if gt else .83)
    rear=2.00 if suv else (1.66 if gt else 1.60)
    y=belt-.11
    loft([(front,w*.77,y,belt+.01,.035),(front+.08,w*.944,y,belt+.059,.035),
          (a-.09,w*.955,y,crown-.125,.116),(a,w*.96,y,crown-.052,.132),
          (a+.25,w*.958,y,crown-.023,.142),(b-.22,w*.958,y,crown-.022,.137),
          (b,w*.952,y,crown-.064,.138),(b+.12,w*.941,y,crown-.112,.135),
          (rear-.06,w*.887,y,belt+.104,.094),(rear,w*.84,y,belt+.045,.082)],GLASS,.36)
    loft([(a-.058,w*.726,crown-.081,crown-.068,0),(a+.07,w*.794,crown-.082,crown-.022,0),
          (a+.34,w*.817,crown-.062,crown-.004,0),(b-.35,w*.828,crown-.055,crown,0),
          (b,w*.781,crown-.085,crown-.029,0),(b+.126,w*.732,crown-.132,crown-.089,0)],PAINT,.49)
    # Painted shoulders either side of the rear screen.
    for s in [-1,1]:
        def p(x,y,z):return (s*x,y,z)
        strip([p(w*.837,crown-.13,b+.09),p(w*.881,belt+.065,rear-.12)],.077,PAINT)
        strip([p(w*.882,belt,front+.044),p(w*.83,crown-.081,a),p(w*.795,crown-.046,a+.23),
               p(w*.79,crown-.052,b-.15),p(w*.815,crown-.085,b),p(w*.881,belt+.017,rear-.04)],.046,PAINT)
        strip([p(w*.933,belt,front+.16),p(w*.947,belt+.016,.05),p(w*.935,belt+.041,rear-.17)],.013,SILVER)
        if not gt: strip([p(.946*w,belt,.192),p(.815*w,crown-.055,.308)],.048,DARK)
        if suv:
            strip([p(w*.731,crown-.045,a+.11),p(w*.716,crown+.019,a+.253),
                   p(w*.71,crown+.032,b-.19),p(w*.717,crown-.071,b+.03)],.028,SILVER)
            strip([p(w*.831,crown-.082,b-.17),p(w*.857,belt+.072,b+.23)],.095,SILVER)
        m.box(p(w*.971,bottom+.06,0),(.054,.12 if suv else .062,1.91),DARK)
        m.box(p(w*.989,bottom+.088,0),(.03,.022,1.89),ACCENT if gt else SILVER)
        strip([p(w*.926,belt,-.689),p(w*1.07,belt+.07,-.716)],.023,DARK)
        loft([(-.81,.033,belt+.033,belt+.126,0),(-.755,.11,belt+.025,belt+.137,0),
              (-.674,.13,belt+.024,belt+.13,0),(-.654,.108,belt+.04,belt+.114,0)],PAINT,.62,s*w*1.087)
        m.box(p(w*1.087,belt+.081,-.649),(.18,.058,.01),GLASS)
        for axle in [front_z,rear_z]:
            r=radius*1.108
            strip([p(w*(.985+.009*sin(j*pi/24)),radius+r*sin(j*pi/24),axle+r*cos(j*pi/24)) for j in range(25)],.031 if suv else .013,DARK if suv else PAINT)
        # Recessed lamp pockets and daytime running lights.
        top=belt*.714
        z=-half+.006
        if suv:
            m.box(p(.64,top-.045,z),(.243,.22,.054),DARK)
            for j in [-1,0,1]: m.box(p(.642,top-.041+j*.058,z-.028),(.158,.03,.015),LED)
            strip([p(.48,top+.092,z-.018),p(.714,top+.076,z-.018),p(.802,top+.055,z+.127)],.018,LED)
            strip([p(.746,top+.024,z-.019),p(.743,top-.154,z-.019),p(.61,top-.164,z-.019)],.017,LED)
        elif gt:
            light_pocket(s)
            loft([(z-.033,.119,.196,.411,.27),(z-.013,.148,.183,.425,.23),
                  (z+.094,.164,.173,.438,.25)],DARK,.45,s*.694)
            for j in range(4):
                blade(s*.687,.117-j*.006,z-.049,.081,.219+.05*j,.011,ACCENT if j==0 else SILVER)
        else:
            strip([p(.419,top-.026,z),p(.652,top+.009,z+.031),p(w*.899,top+.095,z+.24)],.072,DARK)
            strip([p(.436,top-.049,z-.071),p(.662,top-.017,z-.043),p(w*.88,top+.084,z+.166)],.016,LED)
            for dx in [.509,.612]:
                m.bar(p(dx,top+.003,z-.07),p(dx,top+.003,z-.089),.046,SILVER,20)
                m.bar(p(dx,top+.003,z-.089),p(dx,top+.003,z-.094),.033,LED,20)
        if not gt:
            m.box(p(.601,bottom+.145,-half+.005),(.213,.078,.05),DARK)
            m.box(p(.601,bottom+.145,-half-.022),(.142,.014,.012),LED)
        light_pocket(s,True)
        m.bar(p(.602,bottom+.107,half-.079),p(.602,bottom+.107,half+.039),.062,SILVER,28)
        m.bar(p(.602,bottom+.107,half+.039),p(.602,bottom+.107,half+.045),.052,DARK,28)
    m.box((0,belt*.796,half+.015),(.93,.05,.042),RED if gt else SILVER)
    grille_y=belt*(.565 if suv else .564)
    m.box((0,grille_y,-half),(.959 if suv else .828,.313 if suv else .19,.043),DARK)
    for j in range(-2,3):
        m.box((0,grille_y+j*(.063 if suv else .036),-half-.024),(.936 if suv else .812,.013,.011),SILVER if not gt else DARK)
    m.box((0,bottom+.14,-half+.009),(.92,.168,.056),DARK)
    for j in range(-7,8):m.box((j*.06,bottom+.14,-half-.024),(.009,.13,.019),DARK if gt else SILVER)
    if not gt:
        for s in [-1,1]:
            strip([(s*.465,bottom+.047,-half-.033),(s*.49,bottom+.227,-half-.038),(s*.39,bottom+.25,-half-.04)],.014,SILVER)
        m.box((0,bottom+.064,half),(.99,.071,.035),DARK)
    if suv:
        for s in [-1,1]:
            strip([(s*.367,.758,-half-.053),(s*.471,.745,-half-.053),(s*.471,.502,-half-.053),(s*.384,.435,-half-.053),(s*.022,.435,-half-.053)],.022,SILVER)
        m.box((0,.254,-half-.032),(1.16,.051,.054),SILVER)
        m.box((0,crown-.046,1.788),(1.51,.046,.467),PAINT)
        m.box((0,crown-.075,2.022),(.51,.02,.015),RED)
    if gt:
        for s in [-1,1]:
            m.box((s*.537,1.034,1.974),(.037,.424,.098),DARK)
            loft([(1.746,.011,1.165,1.231,0),(1.826,.014,1.133,1.262,0),
                  (2.1,.014,1.164,1.315,0),(2.19,.009,1.233,1.322,0)],DARK,.32,s*.896)
            strip([(s*.91,1.225,1.78),(s*.91,1.279,1.981),(s*.91,1.311,2.175)],.007,ACCENT)
            for j in range(4):m.box((s*.371,.807+j*.006,-1.435+j*.063),(.206,.02,.035),DARK)
        blade(0,.894,1.755,.41,1.199,.056,DARK)
        blade(0,.893,2.038,.118,1.262,.027,DARK)
        blade(0,.958,-2.35,.47,.133,-.01,DARK)
        m.box((0,.155,-2.331),(1.824,.013,.023),ACCENT)
        m.box((0,.178,2.269),(1.679,.114,.084),DARK)
        for j in range(-5,6):m.box((.145*j,.166,2.307),(.026,.151,.104),DARK)
        for j in range(-7,8):m.box((.059*j,.38,-2.32),(.012,.331,.019),DARK)
        m.box((0,.391,-2.314),(.886,.311,.017),DARK)

def formula():
    loft([(-2.58,.104,.225,.297,0),(-2.39,.154,.205,.332,0),(-1.51,.207,.178,.441,0),
          (-.73,.306,.091,.564,0),(-.457,.395,.084,.611,0),(.461,.433,.076,.682,0),
          (.906,.422,.085,.694,0),(1.63,.203,.167,.539,0),(2.386,.151,.185,.388,0)])
    loft([(.37,.174,.412,.76,0),(.53,.215,.433,1.089,.27),(.714,.197,.428,1.1,.31),
          (1.422,.173,.376,.74,.76),(2.12,.138,.294,.502,.6)],PAINT)
    loft([(-.392,.131,.57,.598,0),(-.21,.251,.577,.653,0),(.366,.248,.575,.665,0),(.503,.169,.58,.658,0)],DARK)
    m.box((0,.082,.463),(1.566,.045,2.027),DARK)
    m.box((0,.941,.507),(.202,.182,.046),DARK)
    for s in [-1,1]:
        def p(x,y,z):return (s*x,y,z)
        loft([(-.527,.243,.21,.484,0),(-.416,.294,.169,.518,0),(.186,.291,.173,.54,0),(.751,.234,.148,.426,0),(1.28,.091,.147,.33,0)],PAINT,.44,s*.448)
        loft([(-.548,.149,.317,.436,0),(-.529,.185,.307,.45,0),
              (-.479,.179,.295,.46,0)],DARK,.5,s*.49)
        for j in range(3):
            blade(s*.49,.136,-.552,.032,.342+j*.033,0,DARK)
        strip([p(.015,.875,-.426),p(.253,.864,-.296),p(.308,.795,.216),p(.278,.636,.454)],.032,DARK)
        for z in (front_z,rear_z):
            for y in [.228,.418]:
                for d in [-1,1]:m.bar(p(.152,y,z+.355*d),p(.86,.344,z),.021,DARK,10)
        loft([(-2.658,.014,.063,.119,0),(-2.591,.027,.062,.212,0),(-2.18,.027,.061,.335,0),(-2.012,.019,.062,.357,0)],PAINT,.31,s*.945)
        strip([p(.974,.092,-2.576),p(.974,.161,-2.362),p(.974,.179,-2.042)],.01,ACCENT)
        strip([p(.363,.461,-.497),p(.691,.459,-.436),p(.73,.451,.192),p(.652,.382,.731),p(.447,.299,1.154)],.022,ACCENT)
        for j in range(7):m.box(p(.515,.54-j*.005,.17+j*.063),(.188,.016,.038),DARK)
        m.bar(p(.161,.142,-2.439),p(.103,.251,-2.289),.028,DARK)
        m.box(p(.739,.098,.323),(.047,.103,1.51),DARK)
        loft([(2.02,.012,.694,.827,0),(2.137,.021,.594,.945,0),(2.419,.022,.578,.983,0),
              (2.564,.016,.65,.972,0)],PAINT,.34,s*.538)
        m.bar(p(.121,.276,2.08),p(.121,.805,2.372),.032,DARK)
        m.bar(p(.286,.491,-.45),p(.482,.676,-.52),.021,DARK)
        loft([(-.596,.025,.684,.7,0),(-.567,.088,.66,.734,0),(-.49,.11,.653,.738,0),
              (-.468,.099,.66,.731,0)],PAINT,.63,s*.519)
        loft([(-.47,.091,.664,.727,0),(-.466,.084,.669,.721,0)],GLASS,.66,s*.519)
        for j in range(3):
            blade(s*.548,.407,-2.669+j*.164,.206,.087+j*.057,.039,DARK if j==0 else PAINT)
        m.box(p(.487,.824,2.551),(.056,.211,.022),RED)
    m.bar((0,.54,-.426),(0,.886,-.426),.028,DARK,12)
    blade(0,.53,2.141,.399,.788,.085,DARK)
    blade(0,.53,2.293,.246,.879,.067,DARK)
    m.box((0,.342,2.427),(.58,.22,.129),DARK)
    m.box((0,.505,2.412),(.106,.091,.042),RED)
    for j in range(-4,5):m.box((j*.137,.165,2.362),(.022,.161,.342),DARK)
    m.box((0,.13,2.125),(1.33,.069,.621),DARK)

def save(style):
    global m,length,w,height,front_z,rear_z,radius
    reset()
    m=Model()
    length,w,height,front_z,rear_z,radius=SPECS[style]
    if style in ('creta','scala'):
        from touring import build
        build(m,style,SPECS[style],CODES)
    elif style=='formula':formula()
    else:road_car(style)
    obj=m.build('Body')
    bpy.context.view_layer.objects.active=obj
    bm=bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    # Open glazing sheets have no enclosed volume to infer the outside.
    bm.faces.ensure_lookup_table()
    for start,end,side in getattr(m,'side_glazing',[]):
        sheet=bm.faces[start:end]
        if sum(f.normal.x*f.calc_area() for f in sheet)*side<0:
            bmesh.ops.reverse_faces(bm,faces=sheet)
    bm.to_mesh(obj.data)
    bm.free()
    layer=obj.data.uv_layers.new()
    for poly in obj.data.polygons:
        code=CODES.index(m.col[poly.index])
        for i in poly.loop_indices:layer.data[i].uv=((code+.5)/8,.5)
    obj.select_set(True)
    base=ROOT/'art/coachwork'/style
    # Runtime shell meshes share the original fleet's local axis convention.
    from mathutils import Matrix
    turn=Matrix.Rotation(pi,4,'Z')
    obj.data.transform(turn)
    bpy.ops.export_scene.gltf(filepath=str(base.with_suffix('.glb')),export_format='GLB',export_materials='NONE',export_yup=True,use_selection=True)
    obj.data.transform(turn)
    bpy.ops.import_scene.gltf(filepath=str(ROOT/'game/assets/coachwork/wheel3.glb'))
    wheel=next(o for o in bpy.context.scene.objects if o.type=='MESH' and o!=obj)
    for sign in [-1,1]:
        for z in [front_z,rear_z]:
            twin=wheel.copy()
            bpy.context.collection.objects.link(twin)
            twin.location=xyz((sign*(w-.15),radius,z))
            twin.scale=(radius,)*3
            twin.rotation_euler.z=pi if sign<0 else 0
    bpy.data.objects.remove(wheel,do_unlink=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(base.with_suffix('.blend')),compress=True)

if __name__=='__main__':
    for style in SPECS:
        if '--road-only' not in sys.argv or style in ('creta','scala'): save(style)
