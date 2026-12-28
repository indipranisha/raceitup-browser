"""Blender authoring for the player cabin, race helmet and five forged wheels.
Run with the same bpy Python as models.py. Coordinates relative to eye level."""
from models import Model, OUT, ROOT, reset, export, wheels
from math import pi, tau, cos, sin
import bpy

leather, cloth, shell, copper, chrome, visor = '181d25','303844','e2e5eb','db4118','b8c1c9m','193552m'

def form(m,origin,sections,mat,n=24,arc=pi):
    """Sweep elliptical stations from bottom to top about the vertical axis."""
    x,y,z=origin
    pts=[(x+w*sin(a),y+h,z+shift-d*cos(a)) for h,w,d,shift in sections
         for a in [(2*i/n-1)*arc for i in range(n+1)]]
    m.add(pts,[(k,k+n+1,k+n+2,k+1) for j in range(len(sections)-1)
               for k in range(j*(n+1),j*(n+1)+n)],mat,True)

def pad(m,p,w,h,d,mat):
    form(m,p,[(h*a,w*b,d*b,0) for a,b in [(-1,.01),(-.92,.65),(-.7,.95),
              (0,1),(.72,.94),(.94,.65),(1,.01)]],mat,16)

def helmet(m):
    form(m,(0,0,0),[(-.155,.005,.005,0),(-.145,.111,.143,-.021),(-.123,.132,.175,-.025),
        (-.071,.142,.167,-.017),(.013,.147,.166,.002),(.068,.14,.154,.012),
        (.11,.114,.127,.017),(.142,.072,.078,.017),(.154,.002,.002,.017)],shell,36)
    for y,w,d,z,h,mat in [(-.139,.132,.17,-.026,.009,leather),(-.112,.137,.178,-.024,.015,copper),
                           (-.078,.144,.176,-.019,.006,cloth),(.066,.143,.161,.009,.013,copper)]:
        form(m,(0,y,z),[(-h/2,w,d,0),(h/2,w,d,0)],mat,36)
    for off,mat in [(.007,leather),(0,visor)]:
        form(m,(0,0,0),[(-.048-off,.146,.175,-.017),(-.025,.151-off,.184+(.007-off),-.01),
             (.028,.152-off,.18+(.007-off),-.004),(.052+off,.147,.169,.001)],mat,32,1.59+off*5)
    for side in (-1,1):
        m.bar((side*.139,0,0),(side*.156,0,0),.032,leather,18)
        m.bar((side*.156,0,0),(side*.16,0,0),.016,chrome,12)
        for i in range(3):
            pad(m,(side*(.013+i*.016),-.095,-.2+i*.003),.005,.011,.003,leather)
    # Raised scalp vent channels, central chin grille and visor ratchets.
    for s in (-1,1):
        for x,paint,r in [(.062,copper,.007),(.074,cloth,.004)]:
            path=[(s*x,y,z) for y,z in [(.082,-.118),(.114,-.08),(.14,-.012),
                                        (.137,.054),(.106,.118),(.067,.15)]]
            for a,b in zip(path,path[1:]): m.bar(a,b,r,paint,10)
        m.bar((s*.16,0,0),(s*.163,0,0),.009,leather,6)
        for j in range(3):
            m.bar((s*.078,-.101+j*.01,-.164),(s*.109,-.094+j*.01,-.135),.003,leather)
    for j in range(2):
        m.bar((-.037,-.109+j*.01,-.202),(.037,-.109+j*.01,-.202),.003,cloth)

def shoulders(m):
    pad(m,(0,-.205,.038),.241,.09,.135,cloth)
    pad(m,(0,-.158,.025),.151,.041,.14,leather)

def cabin(m):
    for x in (0,.78):
        pad(m,(x,-.407,.23),.221,.351,.079,leather)
        for s in (-1,1):
            pad(m,(x+s*.187,-.415,.158),.063,.307,.089,cloth)
            m.bar((x+s*.068,-.19,.213),(x+s*.068,0,.213),.01,chrome)
        pad(m,(x,-.043,.23),.144,.151,.074,leather)
        pad(m,(x,-.04,.194),.128,.134,.057,cloth)
    pad(m,(.39,-.376,.92),.704,.22,.116,leather)
    for x in (0,.78):
        pad(m,(x,-.15,.93),.128,.126,.069,cloth)
    pad(m,(.39,-.306,-.645),.737,.101,.195,leather)
    pad(m,(0,-.407,.016),.21,.262,.135,cloth)
    for s in (-1,1):
        # Flat woven straps with bound edges, brushed adjusters and buckle.
        stations=[(-.147,.06,.126),(-.16,-.03,.131),(-.21,-.124,.134),
                  (-.32,-.139,.108),(-.41,-.146,.075),(-.488,-.129,.034)]
        for j,((y,z,x),(h,d,u)) in enumerate(zip(stations,stations[1:])):
            m.add([(s*x+t*.027,y,z) for t in [-1,1]]+[(s*u+t*.027,h,d) for t in [-1,1]],
                  [(0,1,3,2)],copper)
            for t in [-1,1]:
                m.bar((s*x+t*.026,y,z),(s*u+t*.026,h,d),.0025,leather)
        m.box((s*.108,-.318,-.14),(.061,.043,.014),chrome)
        m.box((s*.108,-.318,-.151),(.044,.024,.009),cloth)
        m.bar((0,-.482,-.124),(0,-.482,-.148),.033,chrome,20)
        for j in range(5):
            pad(m,(s*.066+.78,-.24-j*.062,.146),.078,.028,.019,cloth)
        shoulder=(s*.199,-.224,.012)
        elbow=(s*.237,-.41,-.168)
        hand=(s*.168,-.255,-.421)
        m.bar(shoulder,elbow,.075,cloth,16,.056)
        m.bar(elbow,hand,.059,cloth,16,.041)
        pad(m,elbow,.06,.063,.061,cloth)
        pad(m,hand,.047,.064,.043,leather)
        for j in range(4):
            pad(m,(s*.145,-.225-.019*j,-.448),.016,.01,.022,leather)
        m.bar(hand,(s*.181,-.289,-.382),.046,copper,14)
    for i in range(24):
        def grip(a):
            return (.178*sin(a),-.26+.178*cos(a),-.42-.033*cos(a))
        m.bar(grip(i*tau/24),grip((i+1)*tau/24),.016,leather)
    m.bar((-.164,-.267,-.42),(.164,-.267,-.42),.028,cloth)

if __name__=='__main__':
    import sys
    for i in range(0 if '--driver-only' in sys.argv else 5):
        reset()
        wheels(i)
    for name in ('pilot','single_seater'):
        reset()
        m=Model()
        helmet(m)
        m.build('Helmet')
        m=Model()
        shoulders(m)
        if name=='pilot':
            cabin(m)
        m.build(name)
        bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art/coachwork'/f'{name}.blend'),compress=True)
        export(OUT/f'{name}.glb')
