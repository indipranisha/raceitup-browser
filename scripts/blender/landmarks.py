"""Original architectural miniatures for the continuous World Tour."""
from models import *
from random import Random
out=ROOT/'game/assets/world'
out.mkdir(exist_ok=True)
cream='f8e5bd';bronze='815132m';gold='efae36m';glass='366683m';ivory='fff5e5';steel='347197m';roof='353c51m';stone='b59b80';red='cc3523'
def paris():
    levels=[(0,10),(4,8.4),(11,5.4),(18,3.5),(23,2.65),(34,1.45),(46,.63),(51,.35)]
    for i,((y,a),(u,b)) in enumerate(zip(levels,levels[1:])):
        for s in (-1,1):
            for k in (-1,1):
                bar((s*a,y,k*a),(s*b,u,k*b),max(.17,a*.105),bronze,6,max(.13,b*.105))
                for j in range(4):
                    def pos(f,sign,along):
                        r=a+(b-a)*f
                        pt=(s*r,y+(u-y)*f,sign*r)
                        return pt if along else pt[::-1]
                    for along in (True,False):
                        bar(pos(j/4,k,along),pos((j+1)/4,-k,along),.074 if i>3 else .12,bronze,4)
        if i in [1,3,5]:
            box((0,u,0),(b*2+2,.89,b*2+2),bronze)
            box((0,u+.4,0),(b*2+2.2,.12,b*2+2.2),gold)
    for s in [-1,1]:
        for j in range(-8,8):
            def arch(a):return (a,9.7-.109*a*a,s*(5.8+.032*a*a))
            bar(arch(j),arch(j+1),.27,bronze)
    bar((0,51,0),(0,57,0),.18,steel,8,.05)
def london():
    box((0,17,0),(7,34,7),stone)
    for k in [-1,1]:
        for i in range(-3,4):
            for j in [0,1]:
                x=(i,15,k*3.53)
                box(x if j==0 else x[::-1],(.45,28,.45),cream)
    for h in [5,12,19,26,29,35,37]:box((0,h,0),(7.8,.42,7.8),gold)
    for i in range(4):
        a=i*pi/2
        def clock(x,y,z):return (sin(a)*z+cos(a)*x,32+y,cos(a)*z-sin(a)*x)
        bar(clock(0,0,3.48),clock(0,0,3.62),3,roof,48)
        bar(clock(0,0,3.63),clock(0,0,3.7),2.72,ivory,48)
        for j in range(12):
            r=tau*j/12
            bar(clock(2.22*sin(r),2.22*cos(r),3.74),clock(2.56*sin(r),2.56*cos(r),3.74),.083,roof)
        for x,y in [(1.7,1.28),(-1.45,1.09)]:bar(clock(0,0,3.8),clock(x,y,3.8),.124,roof)
    for y,w,h in [(37,5.6,9),(46,2.3,5),(51,.22,4)]:bar((0,y,0),(0,y+h,0),w,roof if h>4 else gold,4,.05)
def bridge():
    for s in [-1,1]:
        for k in [-1,1]:
            x,z=10*s,22*k
            box((x,10,z),(3.6,20,5),stone)
            for y in (5,14,20):box((x,y,z),(4.1,.54,5.5),cream)
            for dx in [-1.6,1.6]:
                for dz in [-2,2]:
                    bar((x+dx,0,z+dz),(x+dx,21,z+dz),.61,cream)
                    bar((x+dx,21,z+dz),(x+dx,24,z+dz),.89,roof,8,0)
            bar((x,20,z),(x,27,z),3.25,roof,4,.05)
            for j in range(11):
                a=j*3
                bar((9*s,17*(1-a/33)**2+1,z+a*k),(9*s,17*(1-(a+3)/33)**2+1,z+(a+3)*k),.21,steel)
                bar((9*s,0,z+a*k),(9*s,17*(1-a/33)**2+1,z+a*k),.08,ivory)
        box((0,15,s*22),(20,4,4),cream)
        for j in range(-7,8,2):box((j,15,s*22),(1.2,2,4.1),glass)
        box((s*9,16,0),(1,2,44),steel)
        for j in range(-22,22,2):
            bar((s*9.55,15,j),(s*9.55,17,j+2),.13,ivory)
            bar((s*9.55,17,j),(s*9.55,15,j+2),.13,ivory)
def liberty():
    patina='63a693m'
    for h,w,r in [(0,10,2),(2,8,2),(4,6,8),(12,7,1),(13,5,2)]:box((0,h+r/2,0),(w*1.6,r,w*1.6),stone if r>1 else cream)
    m.turn((0,0,0),[(15,4.2),(22,3.4),(27,2.6),(31,3.25),(32,1.0),(33,1.2),(34,1.56),(36,1.53),(36.8,.06)],patina)
    for j in range(22):
        a=j*tau/22
        bar((4.1*cos(a),15,4.1*sin(a)),(2.9*cos(a+.35),30,2.9*sin(a+.35)),.31,patina,5,.12)
    bar((0,35.5,0),(0,36.4,0),2.1,patina,20)
    for i in range(-3,4):
        a=i*.46
        bar((0,35,0),(4.6*sin(a),36+3.7*cos(a),-.2),.47,patina,6,.035)
    bar((-2.3,30,0),(-5,35,.1),1.7,patina,11,1.1)
    bar((-5,35,.1),(-6.6,41,.2),1.1,patina,12,.65)
    bar((-6.6,40,0),(-6.6,44,0),.63,patina,14,1.44)
    m.turn((-6.6,44,0),[(0,.7),(1.6,1.4),(3,.75),(4.9,.01)],gold)
    bar((2,31,0),(4.1,26,1),1.28,patina)
    box((4.1,29,1.7),(3.4,5.3,.93),'448974',.28)
def pyramids():
    for x,z,r in [(0,0,24),(43,-29,17),(-49,-48,32)]:
        for k in range(32):
            w=2*r*(32-k)/32
            box((x,(k+.5)*r/22,z),(w,r/21.8,w),['dbac65','eabe77','e1ad62'][k%3] if k<30 else gold)
def dubai():
    for j in range(15):
        h=94-j*5.7
        a=j*tau/3
        r=.87+j*.48
        x,z=r*cos(a),r*sin(a)
        bar((x,0,z),(x,h,z),2.5,glass,18)
        for y in range(2,int(h),3):bar((x,y,z),(x,y+.21,z),2.56,'b1ced4m',16)
        bar((x,h,z),(x,h+1,z),2.6,'d0dde1m',16)
    bar((0,0,0),(0,111,0),1.7,steel,16,.08)
def taj():
    box((0,1,0),(44,2,44),ivory)
    box((0,9,0),(24,14,24),cream)
    def dome(x,y,z,r):
        m.turn((x,y,z),[(h*r,a*r) for h,a in [(0,.96),(.14,.94),(.16,.81),(.52,.81),(.86,1.02),(1.19,.96),(1.48,.76),(1.78,.34),(2.04,.04)]],ivory)
        bar((x,y+2*r,z),(x,y+2.4*r,z),.098*r,gold,8,.01)
    dome(0,16,0,7.8)
    for i in [-1,1]:
        for k in [-1,1]:
            x,z=i*19,k*19
            bar((x,2,z),(x,22,z),1.25,ivory,16,.7)
            for y in (8,15,21.9):bar((x,y,z),(x,y+.52,z),1.38,cream,16)
            dome(x,22,z,1.3);dome(i*8,16,k*8,2.7)
    for d in range(4):
        a=d*pi/2
        def pos(x,y,z):return (cos(a)*x+sin(a)*z,y,cos(a)*z-sin(a)*x)
        for j in [-9,-6,0,6,9]:
            r=3.46 if j==0 else 1.04
            for y in ([2] if j==0 else [2,8]):
                h=9 if j==0 else 3
                box(pos(j,y+h*.5,12.06),(r*2,h,.19),roof,a)
                for k in range(12):
                    w=r*(1-(k/12)**1.6)**.68
                    box(pos(j,y+h+(k+.5)*r/12,12.06),(w*2,r/12+.02,.18),roof,a)
        for j in [-11.8,-7.5,-4.4,4.4,7.5,11.8]:
            bar(pos(j,2,12),pos(j,17.3,12),.34,ivory,8)
        box(pos(0,16,12),(9.4,1.3,.88),ivory,a)
def mountain(fuji):
    rng=Random(729)
    layers=[(0,1),(.24,.61),(.48,.4),(.64,.28),(.83,.173),(1,.096)] if fuji else [(0,1),(.28,.76),(.47,.46),(.72,.32),(.86,.18),(1,.001)]
    for center in ([0] if fuji else [-64,0,64]):
        width=103 if fuji else 81
        h=90 if fuji else rng.uniform(81,130)
        rings=[]
        for v,r in layers:
            row=[]
            for i in range(60):
                a=tau*i/60
                rad=width*r*rng.uniform(.91,1.07)
                y=h*(v+(rng.uniform(-.1,.08) if 0<v<1 else 0))
                row.append((center+rad*sin(a)+(0 if fuji else v*24),y,rad*cos(a)))
            rings.append(row)
        for j in range(len(rings)-1):
            for i in range(60):
                ps=[rings[j][i-1],rings[j][i],rings[j+1][i],rings[j+1][i-1]]
                m.add(ps,[(0,1,2),(0,2,3)],('eef6ff' if i%3 else 'cadfee') if j>=3 else ['43564d','676c73','58657c'][j])
    if fuji:bar((0,h-.15,0),(0,h,0),11,ivory,48)
def opera():
    box((0,1.6,0),(47,3.2,48),stone)
    for i in range(6):
        box((0,3.2+i*.22,0),(45-i,.23,45-i),cream)
    for side in [-1,1]:
        for j,h in enumerate([11,16,22,13]):
            base=14-j*10
            x=side*10
            box((x,6,base),(17,5,10),glass)
            def sail(u,v):
                return (x+u*8.7*(1-v**2),6+h*v*(1-.61*u*u),base+v*12-(1-v)*7+u*u*4)
            for k in range(26):
                u=k/13-1
                for t in range(12):
                    v=t/12
                    pts=[sail(u,v),sail(u+1/13,v),sail(u+1/13,v+1/12),sail(u,v+1/12)]
                    m.add(pts,[(0,1,2,3),(3,2,1,0)],ivory if k%2 else 'f1ebd8')
                    if k%3==0:bar(pts[0],pts[3],.09,ivory,5)
def beach():
    for i in range(8):
        box((0,1.2,-i*6),(5,.42,6),stone)
        for side in [-1,1]:bar((side*2.28,-4,-i*6),(side*2.28,2,-i*6),.22,bronze)
    for x,z in [(0,-39),(-13,-26),(13,-26)]:
        box((x,2.9,z),(7,3.5,7),cream)
        box((x,3.2,z),(7.1,1.65,7.1),glass)
        bar((x,4.7,z),(x,8,z),6.9,'c08738',8,0)
        for a in [-3,3]:
            for b in [-3,3]:bar((x+a,-4,z+b),(x+a,4,z+b),.27,bronze)
for i,func in enumerate([paris,london,liberty,pyramids,dubai,taj,lambda:mountain(False),lambda:mountain(True),opera,beach,bridge]):
    reset()
    m=Model();bar=m.bar;box=m.box
    func()
    m.build('World Tour %02d'%i)
    export(out/f'site{i}.glb')
