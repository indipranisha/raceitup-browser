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
            strip([p(.423,top+.014,z+.038),p(.724,top+.056,z+.065),p(.908,top+.112,z+.204)],.085,DARK)
            for j in range(3):
                strip([p(.465+j*.041,top+.048-j*.035,z-.055),p(.729,top+.091-j*.033,z-.032),p(.882,top+.128-j*.028,z+.116)],.011,LED)
            m.box(p(.72,.293,z+.017),(.324,.226,.129),DARK)
            for j in range(3):m.box(p(.713,.224+.065*j,z-.055),(.291,.015,.021),ACCENT if j==0 else DARK)
        else:
            strip([p(.419,top-.026,z),p(.652,top+.009,z+.031),p(w*.899,top+.095,z+.24)],.072,DARK)
            strip([p(.436,top-.049,z-.071),p(.662,top-.017,z-.043),p(w*.88,top+.084,z+.166)],.016,LED)
            for dx in [.509,.612]:
                m.bar(p(dx,top+.003,z-.07),p(dx,top+.003,z-.089),.046,SILVER,20)
                m.bar(p(dx,top+.003,z-.089),p(dx,top+.003,z-.094),.033,LED,20)
        if not gt:
            m.box(p(.601,bottom+.145,-half+.005),(.213,.078,.05),DARK)
            m.box(p(.601,bottom+.145,-half-.022),(.142,.014,.012),LED)
        if not suv:
            strip([p(.448,tail_y,half+.015) for tail_y in [belt*.81,belt*.72]]+[p(.63,belt*.71,half+.015)],.015,RED)
        m.box(p(.65,bottom+.145,half),(.18,.028,.047),RED)
        m.bar(p(.602,bottom+.075,half-.04),p(.602,bottom+.075,half+.039),.056,SILVER,20)
        m.bar(p(.602,bottom+.075,half+.039),p(.602,bottom+.075,half+.045),.046,DARK,20)
        tail=belt*.796
        strip([p(.421,tail,half+.009),p(.706,tail,half-.003),p(.906*w,tail+.014,half-.107)],.077,DARK)
        for dh in [-.038,.025]:
            strip([p(.42,tail+dh,half+.089),p(.711,tail+dh,half+.066),p(.944*w,tail+.012+dh,half-.132)],.016,RED)
        if suv:strip([p(.72,tail+.038,half+.062),p(.72,tail-.189,half+.053),p(.58,tail-.189,half+.053)],.022,RED)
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
            m.box((s*.908,1.222,1.974),(.033,.174,.455),ACCENT)
            for j in range(4):m.box((s*.371,.807+j*.006,-1.435+j*.063),(.206,.02,.035),DARK)
        m.box((0,1.223,1.975),(1.82,.059,.371),DARK)
        m.box((0,1.241,2.156),(1.816,.067,.026),ACCENT)
        m.box((0,.125,-2.178),(1.87,.045,.291),DARK)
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
        m.box(p(.49,.381,-.517),(.36,.138,.059),DARK)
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
        m.box(p(.538,.79,2.307),(.045,.377,.531),PAINT)
        m.bar(p(.121,.276,2.08),p(.121,.805,2.372),.032,DARK)
        m.bar(p(.286,.491,-.45),p(.482,.676,-.52),.021,DARK)
        m.box(p(.519,.692,-.52),(.177,.085,.119),ACCENT)
        for j in range(3):
            m.box(p(.55,.091+j*.064,-2.591+j*.165),(.808,.042,.171),DARK if j==0 else PAINT,s*-.088)
        m.box(p(.487,.824,2.551),(.056,.211,.022),RED)
    m.bar((0,.54,-.426),(0,.886,-.426),.028,DARK,12)
    m.box((0,.83,2.351),(1.05,.106,.335),DARK)
    m.box((0,.913,2.471),(1.062,.052,.131),ACCENT)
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
