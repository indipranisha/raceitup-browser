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
        m.bar((s*.144,-.191,.067),(s*.105,-.423,-.138),.025,copper,10)
        shoulder=(s*.199,-.224,.012)
        elbow=(s*.237,-.41,-.168)
        hand=(s*.168,-.255,-.421)
        m.bar(shoulder,elbow,.075,cloth,16,.056)
        m.bar(elbow,hand,.059,cloth,16,.041)
        pad(m,elbow,.06,.063,.061,cloth)
        pad(m,hand,.047,.064,.043,leather)
        m.bar(hand,(s*.181,-.289,-.382),.046,copper,14)
    for i in range(24):
        def grip(a):
            return (.178*sin(a),-.26+.178*cos(a),-.42-.033*cos(a))
        m.bar(grip(i*tau/24),grip((i+1)*tau/24),.016,leather)
    m.bar((-.164,-.267,-.42),(.164,-.267,-.42),.028,cloth)

if __name__=='__main__':
    for i in range(5):
        reset()
        wheels(i)
    for name in ('pilot','single_seater'):
        reset()
        m=Model()
        helmet(m)
        if name=='pilot':
            cabin(m)
        m.build(name)
        bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art/coachwork'/f'{name}.blend'),compress=True)
        export(OUT/f'{name}.glb')
