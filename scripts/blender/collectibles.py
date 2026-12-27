"""RaceItUp die-cast collection. Build with Python 3.13 + bpy 5.2.
Run from any directory. Pass individual asset names for a partial bake.
The only mesh dependency is this project's editable GT coachwork.
"""
from pathlib import Path
from math import pi, tau, sin, cos, sqrt, radians
import os
import sys

import bpy
from mathutils import Vector
from mathutils.geometry import tessellate_polygon

ROOT = Path(__file__).resolve().parents[2]
DEST = Path(os.environ.get("RENDER_DIR", ROOT / 'game/assets/collectibles'))
DEST.mkdir(parents=True, exist_ok=True)


def metal(name, hex_color, metallic=.89, rough=.19, coat=.26):
    rgb = bytes.fromhex(hex_color)
    mat = bpy.data.materials.new(name)
    node = mat.node_tree.nodes.get('Principled BSDF')
    node.inputs['Base Color'].default_value = [pow(x / 255, 2.2) for x in rgb] + [1]
    node.inputs['Metallic'].default_value = metallic
    node.inputs['Roughness'].default_value = rough
    node.inputs['Coat Weight'].default_value = coat
    node.inputs['Coat Roughness'].default_value = .105
    return mat


def finish(obj, mat, bevel=0, smooth=True):
    obj.data.materials.append(mat)
    obj.name = mat.name
    if smooth:
        for p in obj.data.polygons:
            p.use_smooth = True
    if bevel:
        m = obj.modifiers.new('Machined edge', 'BEVEL')
        m.width, m.segments, m.harden_normals = bevel, 4, True
        obj.modifiers.new('Flat faces', 'WEIGHTED_NORMAL')
    return obj


def mesh(vertices, faces, mat, bevel=0, smooth=True):
    data = bpy.data.meshes.new(mat.name)
    data.from_pydata(vertices, [], faces)
    data.update()
    obj = bpy.data.objects.new(mat.name, data)
    bpy.context.collection.objects.link(obj)
    return finish(obj, mat, bevel, smooth)


def orb(p, r, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=40, location=p)
    obj = bpy.context.object
    obj.scale = (r,)*3 if isinstance(r, (float, int)) else r
    return finish(obj, mat)


def tube(points, r, mat, loop=False, soft=False):
    c = bpy.data.curves.new(mat.name, 'CURVE')
    c.dimensions, c.bevel_depth, c.bevel_resolution, c.use_fill_caps = '3D', r, 4, True
    s = c.splines.new('BEZIER' if soft else 'POLY')
    pts = s.bezier_points if soft else s.points
    pts.add(len(points)-1)
    for v, p in zip(pts, points):
        if soft:
            v.co = p
            v.handle_left_type = v.handle_right_type = 'AUTO'
        else:
            v.co = (*p, 1)
    s.use_cyclic_u = loop
    c.materials.append(mat)
    obj = bpy.data.objects.new(mat.name, c)
    bpy.context.collection.objects.link(obj)
    return obj


def ring(z, r, width, mat):
    bpy.ops.mesh.primitive_torus_add(major_segments=128, minor_segments=16,
                                    major_radius=r, minor_radius=width, location=(0, 0, z))
    return finish(bpy.context.object, mat)


def loft(profile, mat, bevel=0, n=128, wave=None, smooth=True):
    verts, faces = [], []
    for k, (z, r) in enumerate(profile):
        for j in range(n):
            a = tau*j/n
            dr, dz, twist = wave(a, z, r) if wave else (0, 0, 0)
            verts.append(((r+dr)*cos(a+twist), (r+dr)*sin(a+twist), z+dz))
            if k:
                i, b = (k-1)*n+j, (k-1)*n+(j+1)%n
                faces.append((i, b, b+n, i+n))
    faces.extend([tuple(reversed(range(n))), tuple(range(len(verts)-n, len(verts)))])
    return mesh(verts, faces, mat, bevel, smooth)


def badge(points, y, depth, mat, bevel):
    n = len(points)
    v = [(x, y+d, z) for d in (0, depth) for x, z in points]
    f = [(i, (i+1)%n, n+(i+1)%n, n+i) for i in range(n)]
    return mesh(v, f + [tuple(reversed(range(n))), tuple(range(n, 2*n))], mat, bevel, False)


def star_at(x, y, z, size, mat):
    def outline(r):
        return [(x+sin(i*pi/5)*r*(.47 if i%2 else 1),
                 z+cos(i*pi/5)*r*(.47 if i%2 else 1)) for i in range(10)]
    badge(outline(size), y, size*.19, mat, size*.036)
    base = [(u, y-.008*size, w) for u, w in outline(size*.866)]
    mesh(base+[(x, y-size*.32, z)], [(10, (i+1)%10, i) for i in range(10)], mat, 0, False)


def star():
    star_at(0, 0, 0, 1, gold)
    return (10, 9, -8)


def cup():
    # Lathed cup, reeded foot, enamel checker ribbon and cast handles.
    loft([(-1,.57),(-.94,.57),(-.90,.53),(-.69,.49),(-.65,.47)], black, .018)
    for z, r, w in [(-.98,.56,.019),(-.903,.526,.014),(-.664,.476,.016)]:
        ring(z,r,w,gold)
    loft([(-.65,.42),(-.59,.39),(-.54,.25),(-.49,.17),(-.29,.115),
          (-.21,.16),(-.18,.24),(-.13,.25)], gold, .016)
    for z, r in [(-.59,.38),(-.51,.19),(-.18,.235),(-.12,.235)]:
        ring(z,r,.02,gold)
    loft([(-.136,.16),(-.09,.28),(-.04,.39),(.035,.47),(.16,.553),
          (.32,.604),(.49,.633),(.72,.66),(.84,.71),(.88,.69),
          (.85,.662),(.716,.618),(.4,.575),(.19,.508),(.02,.33),(-.08,.12)],gold,.014)
    for z,r,w in [(.48,.635,.013),(.69,.661,.013),(.84,.709,.034),(.11,.532,.014)]:
        ring(z,r,w,gold)
    for j in range(42):
        for k in range(2):
            v = []
            for row in [k,k+1]:
                for col in [j,j+1]:
                    a = tau*col/42
                    r = .64+.0118*row
                    v.append((r*cos(a),r*sin(a),.49+.096*row))
            mesh(v,[(0,1,3,2)],black if (j+k)%2 else gold,0,False)
    for s in [-1,1]:
        tube([(s*x,0,z) for x,z in [(.652,.716),(.94,.80),(1.025,.723),
             (.925,.428),(.69,.237),(.541,.125)]],.058,gold,False,True)
        orb((s*.65,0,.72),.087,gold)
    orb((0,-.59,.28),(.185,.045,.185),black)
    rim=ring(0,.186,.016,gold)
    rim.rotation_euler.x=pi/2
    rim.location=(0,-.62,.28)
    star_at(0,-.649,.28,.155,gold)
    return (-7, 9, 0)


def apple():
    ruby=metal('Candy red','c2041e',.62,.15,.52)
    def ribs(a,z,r):
        return (.042*r*cos(a*5), .023*r*cos(a*5),0)
    loft([(-cos(t)*.86+.20*cos(t)**9,.84*sin(t)*(1-.13*cos(t)))
          for t in [pi*(i+.1)/80.2 for i in range(81)]],ruby,n=144,wave=ribs)
    tube([(0,0,.64),(-.035,0,.82),(.025,.01,1.08)],.042,gold,soft=True)
    v,f=[],[]
    for i in range(41):
        t=i/40
        p=(.0+.74*t,-.018,.88+.19*t+.065*sin(pi*t))
        for j in [-1,0,1]:
            h=j*.17*sin(pi*t)
            v.append((p[0]-.19*h,p[1]+.45*h+.055*abs(h)/.17,p[2]+h))
            a=i*3+j+1
            if i and j<1: f.append((a-3,a-2,a+1,a))
    mesh(v,f,green)
    tube(v[1::3],.009,gold)
    tube(v[::3]+v[2::3][::-1],.014,gold,True)
    return (-16,14,-8)


def pine():
    loft([(-.96,.15),(-.51,.15)],gold,.025)
    for i in range(3):
        r=.85-.13*i
        z=-.73+.42*i
        def flutes(a,h,radius):
            return (.07*radius*cos(a*10),-.092*radius*cos(a*10),0)
        loft([(z,r),(z+.08,r),(z+.26,r*.64),(z+.58,r*.26),(z+.84,.025)],
             green if i!=1 else metal("Fir","078460",.52),.018,200,flutes)
        loft([(z-.023,r),(z+.038,r+.01),(z+.03,r-.08),(z-.023,r-.09)],gold,.01,200,flutes)
    star_at(0,-.058,.99,.235,gold)
    return (12, 7, 0)


def shell():
    # Corrugated nacre fan with a rolled lip and a cultured pearl.
    coral=metal('Apricot','ff7946',.6,.24)
    pearl=metal('Pearl','ffefea',.25,.24,.75)
    def form(i,j):
        a=1.27*(i/96-1)
        t=j/44
        ridge=cos(9*pi*i/96+pi)
        radius=(.08+1.35*t)*(.986-.11*a*a+.023*ridge)
        return (radius*sin(a), -.145*t*ridge-.42*sin(t*2.58)*cos(a),
                radius*cos(a)-.69)
    verts=[form(i,j) for i in range(193) for j in range(45)]
    faces=[(i,i+1,i+46,i+45) for i in range(192*45) if i%45!=44]
    fan=mesh(verts,faces,coral)
    fan.modifiers.new('Shell wall','SOLIDIFY').thickness=-.045
    tube([form(i,44) for i in range(193)],.025,gold)
    for i in [round(i*192/9) for i in range(10)]:
        tube([form(i,j) for j in range(45)],.014,gold)
    for s in [-1,1]:
        lobe=orb((.217*s,0,-.549),(.3,.095,.158),gold)
        lobe.rotation_euler.y=-s*.22
    orb((0,-.32,-.465),.232,pearl)
    return (9,4,-6)


def gem(radius, z, sides, colors, height, twist=0):
    # Facets share vertices at the girdle. Alternate the crown and pavilion cuts.
    v,f=[],[]
    for k,(r,h) in enumerate([(.47,.73),(.74,.53),(1,.02),(.99,-.07),(.56,-.66),(.012,-1)]):
        for i in range(sides):
            a=tau*(i+.5*(k%2 if k!=3 else 0))/sides+twist
            v.append((r*radius*sin(a),r*radius*cos(a),z+h*height))
            if k:
                a=(k-1)*sides+i
                b=(k-1)*sides+(i+1)%sides
                f.extend([(a,b,b+sides),(b+sides,a+sides,a)])
    f.append(tuple(reversed(range(sides))))
    obj=mesh(v,f,colors[0],.004,False)
    for col in colors[1:]:
        obj.data.materials.append(col)
    for i,p in enumerate(obj.data.polygons):
        p.material_index=((i//2)%sides*len(colors)//sides + (1 if i%3==0 else 0))%len(colors)
    return obj


def prism():
    shades=[metal('Crystal',c,.69,.11,.58) for c in
            ['ef2c70','ff7c16','ffd018','00df95','00bcff','4044ff','a440f8','fa30d7']]
    for mat in shades:
        node=mat.node_tree.nodes.get('Principled BSDF')
        node.inputs['Transmission Weight'].default_value=.91
        node.inputs['Metallic'].default_value=.13
        node.inputs['IOR'].default_value=2.14
        node.inputs['Roughness'].default_value=.032
    gem(1,0,16,shades,1.05,-.19)
    return (-12,16,-9)


def snow():
    ice=metal('Glacier','00c2ff',.5,.16)
    for k in range(6):
        a=k*pi/3
        def arm(poly,y,d,mat,b):
            badge([(x*cos(a)-z*sin(a),x*sin(a)+z*cos(a)) for x,z in poly],y,d,mat,b)
        half=[(0,1.14),(.09,.99),(.09,.813),(.268,.964),(.334,.872),
              (.09,.62),(.09,.48),(.242,.61),(.302,.51),(.09,.296),(.09,.1)]
        branch=half+[(-x,z) for x,z in reversed(half[1:])]
        arm(branch,0,.154,silver,.023)
        arm([(0,1.065),(.044,.952),(.044,.2),(-.044,.2),(-.044,.952)],-.016,.028,ice,.009)
    body=loft([(-.06,.343),(.135,.343)],silver,.025,6)
    body.rotation_euler.x=pi/2
    stone=gem(.275,.14,12,[ice,metal('Azure','1764f5',.62),silver],.2)
    stone.rotation_euler.x=pi/2
    return (-12,7,7)


def toffee():
    foil=metal('Rose foil','fc086d',.64,.14)
    sugar=metal('Ivory','fff5df',.25)
    count=216
    def twist(a,z,r):
        return (.009*cos(24*a),0,z*1.32)
    shape=[(-.77*cos(i*pi/72),.59*sin(i*pi/72)**.71) for i in range(73)]
    body=loft(shape,foil,n=count,wave=twist)
    body.data.materials.append(sugar)
    body.data.materials.append(gold)
    for i,p in enumerate(body.data.polygons):
        n=i%36
        p.material_index=1 if n<9 else 2 if n in (9,10,34,35) else 0
    for s in [-1,1]:
        def wrinkle(a,z,r):
            return (.2*r*cos(10*a),.022*cos(10*a),s*z*1.73)
        loft([(s*z,r) for z,r in [(.657,.246),(.765,.129),(.855,.245),(1.208,.48),(1.219,.418),(.95,.27)]],
             gold, .009,120,wrinkle)
        ring(s*.72,.172,.047,foil)
    for o in bpy.context.scene.objects:
        o.rotation_euler.y=pi/2
        o.location=Vector((o.location.z,0,0))
    return (16,8,-17)


def globe():
    water=metal('Cobalt','075dcc',.58,.22)
    orb((0,0,0),1,water)
    def point(lon,lat,r=1.032):
        a,b=radians(lon-33),radians(lat)
        return Vector((r*cos(b)*sin(a),-r*cos(a)*cos(b),r*sin(b)))
    for lon in range(0,180,30):
        tube([point(lon,b,1.001) for b in range(0,360,3)],.005,silver,True)
    for lat in range(-60,75,30):
        tube([point(a,lat,1.001) for a in range(0,360,3)],.005,silver,True)
    # Simplified relief in longitude/latitude. Subdivide to follow the sphere.
    continents=[
        [(-17,16),(-7,34),(11,37),(20,32),(33,31),(42,12),(52,13),(42,-2),(39,-14),(32,-27),(20,-35),(13,-22),(12,-8),(8,4),(-6,5)],
        [(-10,36),(-9,44),(-1,44),(-5,48),(7,54),(12,54),(20,59),(10,55),(5,61),(23,71),(40,65),(62,69),(91,75),(120,71),(162,62),(140,50),(133,42),(128,33),(120,39),(113,23),(102,18),(103,4),(94,16),(90,23),(80,8),(70,22),(58,26),(52,30),(56,22),(45,13),(34,31),(25,40),(36,44),(28,46),(20,40),(15,45),(17,39),(9,44),(2,42)],
        [(-8,50),(-5,59),(1,52)],[(43,-24),(45,-14),(50,-12),(48,-24)],
        [(-78,9),(-52,4),(-34,-6),(-50,-30),(-69,-55),(-74,-22),(-81,-5)],
        [(114,-34),(113,-22),(132,-12),(144,-16),(153,-29),(146,-39),(130,-32)],
        [(-94,18),(-115,34),(-144,66),(-105,72),(-58,51),(-80,28),(-86,13)],
        [(-58,61),(-61,78),(-19,82),(-27,68)]]
    for poly in continents:
        vertices,faces=[],[]
        def patch(a,b,c):
            if max((a-b).length,(a-c).length,(b-c).length)>9:
                x,y,z=(a+b)/2,(b+c)/2,(a+c)/2
                for tri in [(a,x,z),(x,b,y),(z,y,c),(x,y,z)]: patch(*tri)
            else:
                j=len(vertices)
                vertices.extend([point(p.x,p.y) for p in (a,b,c)])
                u,v,w=vertices[-3:]
                faces.append((j,j+1,j+2) if (v-u).cross(w-u).dot(u)>0 else (j,j+2,j+1))
        coords=[Vector(p) for p in poly]
        for a,b,c in tessellate_polygon([coords]):
            patch(coords[a],coords[b],coords[c])
        land=mesh(vertices,faces,green)
        land.data.normals_split_custom_set_from_vertices([v.normalized() for v in vertices])
        edge=[]
        for i,a in enumerate(coords):
            b=coords[(i+1)%len(coords)]
            n=int((a-b).length/3)+1
            edge.extend(point(*a.lerp(b,k/n)) for k in range(n))
        tube(edge,.011,gold,True)
    ring(0,1.136,.043,gold).rotation_euler.y=.38
    return (0,14,-13)


def race_paint():
    # A pair of continuous ivory coachlines on the bonnet, roof and deck.
    paint=metal('Rosso','c50512',.54,.17,.62)
    tree=paint.node_tree
    def math_node(mode,a,b):
        op=tree.nodes.new('ShaderNodeMath')
        op.operation=mode
        tree.links.new(a,op.inputs[0])
        if isinstance(b,float):
            op.inputs[1].default_value=b
        else:
            tree.links.new(b,op.inputs[1])
        return op.outputs[0]
    p=tree.nodes.new('ShaderNodeNewGeometry').outputs['Position']
    xyz=tree.nodes.new('ShaderNodeSeparateXYZ')
    tree.links.new(p,xyz.inputs[0])
    x=math_node('ABSOLUTE',xyz.outputs['X'],0.)
    stripes=math_node('MULTIPLY',math_node('LESS_THAN',x,.207),math_node('GREATER_THAN',x,.034))
    mask=math_node('MULTIPLY',stripes,math_node('GREATER_THAN',xyz.outputs['Z'],.544))
    mix=tree.nodes.new('ShaderNodeMixRGB')
    tree.links.new(mask,mix.inputs[0])
    mix.inputs[1].default_value=(.53,.001,.006,1)
    mix.inputs[2].default_value=(.94,.89,.77,1)
    tree.links.new(mix.outputs[0],tree.nodes.get('Principled BSDF').inputs['Base Color'])
    return paint


def car():
    with bpy.data.libraries.load(str(ROOT/'art/coachwork/gt.blend')) as (src,dst):
        dst.objects=src.objects
    for obj in dst.objects:
        if obj.type!='MESH': continue
        bpy.context.collection.objects.link(obj)
        if obj.name.startswith("Forged wheel"):
            obj.location.x *= 1.198
            obj.scale *= 1.10
            for slot in obj.material_slots:
                if slot.name in ('20232a','101218'):
                    slot.material=metal('Rubber','0b0c11',.08,.48,.0)
        else:
            mats={'176be3m':race_paint(),
                  '254861m':metal('Glass','24394a',.41,.16),
                  'c2d1dam':silver, 'ffc232':gold, '151a24':black}
            for slot in obj.material_slots:
                if slot.name in mats:
                    slot.material=mats[slot.name]
            mod=obj.modifiers.new('Edge roll','BEVEL')
            mod.width,mod.segments=.009,3
    return (132, 20, 7)


assets = dict(cup=cup, apple=apple, pine=pine, star=star, shell=shell,
              prism=prism, snowflake=snow, toffee=toffee, globe=globe, car=car)



def shoot(name):
    global gold, black, green, silver
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.samples=int(os.getenv('SAMPLES','64'))
    scene.cycles.use_denoising=True
    scene.cycles.max_bounces=6
    scene.render.resolution_x=scene.render.resolution_y=int(os.getenv('SIZE','640'))
    scene.render.resolution_percentage=100
    scene.render.film_transparent=True
    scene.view_settings.view_transform='AgX'
    scene.view_settings.look='AgX - Medium High Contrast'
    gold=metal('Champagne gold','ffb53b',.97,.165,.16)
    black=metal('Obsidian','141724',.49,.21)
    green=metal('Emerald','02bf82',.53,.22)
    silver=metal('Rhodium','deedff',.95,.14)
    yaw, pitch, roll = assets[name]()
    bpy.context.view_layer.update()
    camera=bpy.data.cameras.new("Orthographic studio")
    cam=bpy.data.objects.new('Camera',camera)
    bpy.context.collection.objects.link(cam)
    scene.camera=cam
    camera.type='ORTHO'
    cam.rotation_euler=(radians(90-pitch),radians(roll),radians(yaw))
    rot=cam.rotation_euler.to_matrix()
    coords=[]
    for o in scene.objects:
        if o.type=='MESH':
            transform=rot.transposed() @ o.matrix_world.to_3x3()
            offset=rot.transposed() @ o.matrix_world.translation
            coords.extend([transform @ v.co+offset for v in o.data.vertices])
        if o.type=='CURVE':
            coords.extend([rot.transposed() @ (o.matrix_world @ Vector(p)) for p in o.bound_box])
    lo,hi=[Vector([fn(p[j] for p in coords) for j in range(3)]) for fn in [min,max]]
    centre=rot @ ((lo+hi)/2)
    cam.location=centre+rot @ Vector((0,0,12))
    camera.ortho_scale=max((hi-lo)[:2])*1.09
    unit=camera.ortho_scale/2
    scene.world=bpy.data.worlds.new("Studio")
    scene.world.color=(.19,.22,.29)
    # Narrow softboxes produce long highlights on the polished edges.
    for x,y,z,w,h,power,color in [
        (-2,-2.8,3.2,2,3,220,(1,.94,.85)),(3,-1,1,.56,4,170,(.86,.93,1)),
        (0,2,2,3,.6,260,(.86,.93,1)),(-3,.6,.25,.55,3,105,(1,.88,.67)),
        (.38,-3,-1.8,3,.38,50,(1,.9,.81)),(.25,-3,2,1.6,.35,65,(1,1,1))]:
        data=bpy.data.lights.new("Strip",'AREA')
        data.shape='RECTANGLE'
        data.size,data.size_y=w*unit,h*unit
        data.color=color
        data.energy=power*unit*unit
        light=bpy.data.objects.new('Strip',data)
        bpy.context.collection.objects.link(light)
        light.location=centre+rot @ Vector((x,y,z))*unit
        light.rotation_euler=(centre-light.location).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath=str(DEST/(name+'.png'))
    bpy.ops.render.render(write_still=True)


if __name__=='__main__':
    for asset in sys.argv[1:] or assets:
        shoot(asset)
