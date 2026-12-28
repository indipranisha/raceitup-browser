"""Smooth road-car bodies for RaceItUp. Metres, Y up, -Z forward.

All brightwork, lamp bezels and grille blades follow the bumper curvature.
Surface IDs are assigned before the single draw-call glTF export.
"""
from math import sin, cos, exp, sqrt, pi, tau
from mathutils import Vector


def ease(a, b, x):
    t = min(1., max(0., (x-a)/(b-a)))
    return t*t*(3-2*t)


def curve(points, steps=4):
    """Cubic cardinal interpolation without duplicating the end vertices."""
    result = []
    for j, (b, c) in enumerate(zip(points, points[1:])):
        a, d = points[max(0, j-1)], points[min(len(points)-1, j+2)]
        for k in range(steps):
            t = k/steps
            result.append(tuple(y+.5*t*(z-x+t*(2*x-5*y+4*z-w+t*(3*(y-z)+w-x)))
                                for x, y, z, w in zip(a, b, c, d)))
    return result+[points[-1]]


def build(m, style, spec, palette):
    paint, black, glass, chrome, led, red, lens, amber = palette
    length, w, height, front, rear, tyre = spec
    suv = style == 'creta'
    half = length/2
    floor = .184 if suv else .147
    belt = 1.045 if suv else .936
    roof = height-(.054 if suv else 0)
    corner = .38
    n = 72

    def grid(rows, material, closed=False):
        cols = len(rows[0])
        faces, colors = [], []
        for j in range(len(rows)-1):
            for i in range(cols if closed else cols-1):
                a = j*cols+i
                b = j*cols+(i+1)%cols
                faces.append((a, b, b+cols, a+cols))
                if callable(material):
                    colors.append(material(j, i))
        m.add([p for row in rows for p in row], faces, colors[0] if colors else material, True)
        if colors:
            m.col[-len(colors):] = colors

    def pipe(points, r, mat, sides=8):
        # Parallel-transported section, so the specular line never breaks at a joint.
        rings = []
        ref = Vector((0, 1, 0))
        for j, p in enumerate(points):
            d = (Vector(points[min(j+1, len(points)-1)])-Vector(points[max(0, j-1)])).normalized()
            if abs(ref.dot(d)) > .98:
                ref = d.orthogonal().normalized()
            b = d.cross(ref).normalized()
            ref = b.cross(d)
            rings.append([Vector(p)+r*(cos(i*tau/sides)*ref+sin(i*tau/sides)*b) for i in range(sides)])
        grid(rings, mat, True)

    def face_z(x, sign):
        # Broad, convex centre and tighter corner returns under the lamps.
        u = min(1., abs(x)/w)
        return sign*(half-.064*u*u-(corner-.064)*(1-sqrt(max(0., 1-u**6))))

    def deck(z):
        return belt-(.18 if suv else .162)*ease(-.80, -half, z)+(.056 if suv else .075)*ease(-.40, 1.72, z)-.046*ease(1.85, half, z)

    def flank(z, f):
        muscle = exp(-((z-front)/.45)**2)+exp(-((z-rear)/.48)**2)
        return (1-.025*(1-f)**2+(.015 if suv else .012)*muscle-.032*exp(-((f-.32)/.19)**2)
                +.016*exp(-((f-.814)/.058)**2)-.016*ease(.81, 1., f)
                -.019*exp(-((f-.684)/.136)**2)+.008*exp(-((f-.207)/.056)**2))

    # Painted envelope. Each ring carries a true shoulder and rolled lower return.
    rim = []
    for sign in (-1, 1):
        for i in range(n):
            x = -sign*w*sin(pi*(i/n-.5))
            rim.append((x, face_z(x, sign)))
        for i in range(n):
            rim.append((-sign*w, sign*(half-corner)*(1-2*i/n)))
    body = []
    profiles = [(0., .88), (.024, .956), (.079, .992), (.135, 1), (.22, 1),
                (.28, 1), (.35, 1), (.51, 1), (.65, 1), (.724, 1), (.78, 1), (.812, 1), (.838, 1), (.865, 1),
                (.902, 1), (.939, .993), (.967, .979), (.984, .951),
                (.994, .916), (.999, .876), (1., .83)]
    for f, shrink in profiles:
        row = []
        for x, z in rim:
            q = ease(half-.50, half-.12, abs(z))
            side = flank(z, f)*(1-q)+q
            lip = .061*(1-ease(0., .15, f))+.082*ease(.87, 1., f)+.011*exp(-((f-.39)/.074)**2)
            row.append((x*side*shrink, floor+f*(deck(z)-floor), z-lip*q*(1 if z>0 else -1)))
        body.append(row)
    # Continue over the bonnet and deck, with two subtle pressed character lines.
    for j in range(1, 15):
        row = []
        for x, _, z in body[len(profiles)-1]:
            t = 1-j*.0712
            u = abs(x)/w*t
            z *= t
            crown = .021*(1-t*t)+.014*exp(-((u-.64)/.084)**2)*ease(-.75, -1.33, z)
            row.append((x*t, deck(z)+crown, z))
        body.append(row)
    # Project the panel gaps onto the tessellated outer skin. Follow actual
    # ring spacing even around the shoulder where the surface folds inwards.
    def skin(sign,z,f,offset=.001):
        j=next(i for i in range(len(profiles)-1) if profiles[i+1][0]>=f)
        u=(z/(half-corner)+1)*n*.5
        k=int(u)
        def station(row):
            a,b=map(Vector,body[row][n+k:n+k+2])
            return a.lerp(b,u-k)
        v=station(j).lerp(station(j+1),(f-profiles[j][0])/(profiles[j+1][0]-profiles[j][0]))
        return (sign*(v.x+offset),v.y,v.z)

    if suv:
        # Sweep the black lower cladding up at both ends and roll in the
        # hatch beneath the tail lamps. Retain the sill at the wheel wells.
        for j,row in enumerate(body[:len(profiles)]):
            for k,(x,y,z) in enumerate(row):
                inset = .043*ease(1.92,2.1,z)*ease(.45,.635,y)*(1-ease(.65,.746,y))
                row[k]=(x,y,z-inset)
    grid(body, (lambda j,i: black if j<4 else paint) if suv else paint, True)
    # End caps keep the skin closed and normals consistent in Blender.
    m.add(body[0], [tuple(range(len(rim)))], black)
    m.add(body[-1], [tuple(range(len(rim)))], paint)
    # A continuous screen/roof/screen surface. Width, rake, roof station,
    # shoulder radius and screen camber vary along the car.
    front_base = -1.16 if suv else -1.17
    rear_base = 2.09 if suv else 1.74
    roof_start = -.43 if suv else -.25
    roof_end = 1.562 if suv else .73
    roofline = curve([
        (front_base, belt-.044, .92, .18), (front_base+.11, belt+.063, .91, .154),
        (roof_start-.17, roof-.123, .825, .082), (roof_start, roof-.048, .802, .054),
        (roof_start+.19, roof-.014, .798, .025), (.31, roof, .802, 0),
        (roof_end-.13, roof-.022, .80, -.02), (roof_end, roof-.06, .796, -.053),
        (roof_end+.142, roof-.119, .808, -.083),
        (rear_base-.117, belt+.136, .882, -.135), (rear_base, belt+.018, .915, -.165)
    ], 5)
    if suv:
        roofline[30:] = curve([(1.432,roof-.022,.80,-.02),
            (1.562,roof-.044,.807,-.036), (1.754,roof-.098,.816,-.053),
            (1.962,1.262,.877,-.104), (2.09,1.066,.91,-.15)],5)
    # Build across the entire width. Narrow rows ease the edge into the cant rail.
    fractions = [.0,.12,.24,.36,.48,.6,.7,.78,.84,.89,.922,.946,.96,.976,.99,1.]
    fractions = [-u for u in fractions[:0:-1]]+fractions
    def rail(section, u):
        z, h, rw, bow = section
        return (w*u*rw, h-.046*u*u-.037*u**10, z+bow*u*u)
    def roof_mat(j, i):
        u = abs((fractions[i]+fractions[i+1])*.5)
        if u>.952 or 15<=j<35:
            return paint
        return black if u>.898 or j in (0,1,2,14,35,47,48,49) else glass
    grid([[rail(st, u) for u in fractions] for st in roofline], roof_mat)
    # Side glazing is a curved sheet below the roof perimeter, with true
    # B pillars and a swept D pillar on the SUV. No intersecting frame rods.
    m.side_glazing=[]
    for sign in [-1,1]:
        def side_point(j, t):
            x, y, z = rail(roofline[j], 1.)
            base = deck(z)-.052
            return (sign*(x+(w*.973-x)*(1-t)+.016*sin(pi*t)), base+t*(y-base), z)
        levels = [0., .26, .38, .41, .445, .56, .68, .78, .86, .91, .94, .965, .99, 1.]
        # Define the cut line in metres rather than a constant fraction of
        # the glass height to preserve a smooth belt at the windscreen corners.
        def side(j, level):
            _, y, z = rail(roofline[j], 1.)
            a = deck(z)-.052
            sill = belt+.004+.018*z+.025*ease(.69,1.39,z)
            if j<4 or j>46 or y<=sill+.01:
                return side_point(j, level)
            t = (sill-a)/(y-a)
            return side_point(j, level/.41*t if level<.41 else t+(1-t)*(level-.41)/.59)
        def side_mat(j, i):
            if j<7 or j>=(41 if suv else 37):
                if suv and 41<=j<44: return chrome
                if suv and 44<=j<=49 and i>=3: return black
                return paint
            if i<2: return paint
            if i==2: return chrome
            if i>=11: return paint
            z = side(j,levels[i])[2]
            if i in (3,10) or j in (7,40 if suv else 36): return black
            if abs(z-.18)<.069 or (suv and abs(z-1.051)<.067): return black
            return glass
        start=len(m.faces)
        grid([[side(j,f) for f in levels] for j in range(len(roofline))], side_mat)
        m.side_glazing.append((start,len(m.faces),sign))
        if suv:
            rail_path=curve([(roof-.073,-.349),(roof+.004,-.204),(roof+.022,.48),
                             (roof+.003,1.294),(roof-.106,1.466)],6)
            for offset, radius, col in [(0.,.026,black),(.014,.018,chrome)]:
                pipe([(sign*.598,h+offset,z) for h,z in rail_path],radius,col)
            # Brushed cant rail that wraps over the rear quarter glass.
            pipe([Vector(side(j,.984))+Vector((.010*sign,0,0)) for j in range(6,41)], .016, chrome)
        # Tapered lower belt moulding.
        pipe([Vector(side(j,.407))+Vector((.009*sign,0,0)) for j in range(6,42 if suv else 38)], .007, chrome)
        # Flared fenders with a dark inner liner and a restrained rolled edge.
        for axle in (front,rear):
            arc = [(-.35+(pi+.70)*i/44) for i in range(45)]
            def arch(rad, dx):
                return [(sign*(w+dx),tyre+rad*sin(a),axle+rad*cos(a)) for a in arc]
            opening = tyre*1.102
            grid([arch(opening+.005,-.158),arch(opening,-.005),arch(opening+.007,.014),
                  arch(opening+.017,.020),arch(opening+(.061 if suv else .026),.022),
                  arch(opening+(.072 if suv else .036),.002),
                  arch(opening+(.08 if suv else .047),-.028)],lambda j,i: black if suv or j<2 else paint)
            m.bar((sign*(w-.32),tyre,axle),(sign*(w-.31),tyre,axle),tyre*.93,black,40)
        for dy, x, width, col in [(.053,.966,.053,black if suv else paint),(.073,.996,.008,chrome)]:
            if suv or col==paint:
                pipe(curve([(sign*w*x,floor+dy,z) for z in (-.99,-.81,0,.82,1.)]),width,col)
        # Stamped front and rear door returns terminate above the wheel arch.
        seam=.095*half if suv else .096*half
        end=(.444 if suv else .432)*half
        outline=[(-.815,.959),(-.84,.74),(-.837,.36),(-.792,.19),(-.713,.151),
                 (.04,.151),(.693,.154),(.784,.198),(.844,.414),
                 (end,.654),(end+.023,.826),(end+.043,.96)]
        for path in [outline,[(seam,.957),(seam,.72),(seam-.018,.33),(seam-.054,.15)]]:
            pipe([skin(sign,z,f) for z,f in curve(path,6)],.0031,black,6)
        if sign==-1:
            pipe([skin(sign,1.337+.087*cos(a*tau/40),.742+.088*sin(a*tau/40))
                  for a in range(41)],.0027,black,6)
        # Hollowed door pulls with an alloy cap, keyless button and mounting feet.
        for center in (.095*half-.14,(.444 if suv else .432)*half-.15):
            y = height*(.641 if suv else .62)-.099+.015*center/half
            x = w*flank(center,(y-floor)/(deck(center)-floor))
            for dz in (-.064,.064):
                m.bar((sign*(x-.014),y,center+dz),(sign*(x+.025),y,center+dz),.014,black,12)
            grip = curve([(sign*(x+off),y+dy,center+dz) for dz,off,dy in
                          [(-.072,.009,0),(-.058,.029,.002),(.035,.036,.005),(.065,.024,0),(.076,.012,0)]])
            pipe(grip,.013,paint if suv else chrome,12)
            pipe([(a+sign*.009,b+.007,c) for a,b,c in grip],.003,chrome)
            m.bar((sign*(x+.043),y+.004,center+.025),(sign*(x+.05),y+.004,center+.025),.005,black,10)
        # A tapered blade follows the lower rocker between the arches.
        pipe(curve([(sign*(w+dx),floor+dy,z) for dx,dy,z in
                    [(-.028,.131,-.89),(-.004,.119,-.69),(.003,.122,.34),(.008,.146,.73),(-.01,.169,.868)]]),
             .009 if suv else .006,chrome)
        # Wing mirror shell, black gasket, turn repeater and reflective face.
        pipe([(sign*w*.936,belt+.037,-.716),(sign*w*1.084,belt+.102,-.747)],.026,black)
        mirror=[]
        for z, size in [(-.83,.15),(-.813,.61),(-.779,.92),(-.736,1.),(-.681,.97),(-.67,.9),(-.675,.80),(-.681,.03)]:
            mirror.append([(sign*(w*1.09+.119*size*cos(u*tau/24)),belt+.118+.063*size*sin(u*tau/24),z) for u in range(24)])
        grid(mirror,lambda j,i: glass if j==6 else (black if j>3 or i>=12 else (led if j==2 and i==0 else paint)),True)
    # Pivot arms, blade rubbers and windscreen cowl seal.
    for centre in (-.44,.42):
        def screen(u,station):
            return Vector(rail(roofline[station],u))+Vector((0,.007,-.007))
        pipe([screen(centre+t*.033,5) for t in range(-9,10)],.0065,black)
        pipe([screen(centre-.204,3),screen(centre-.09,4),screen(centre,5)],.009,black)
    pipe([screen(t*.04,3) for t in range(-22,23)],.009,black)
    if suv:
        # Closed, cambered roof extension, dark undercut and wrapped tips.
        sections=curve([(1.407,-.048),(1.48,-.018),(1.712,-.023),(1.905,-.039),
                        (1.951,-.049),(1.955,-.070),(1.936,-.083),
                        (1.898,-.092),(1.763,-.108),(1.574,-.112),(1.425,-.095)],3)
        wing=[]
        for j in range(53):
            u=sin(pi*(j/52-.5))
            roll=1-.75*abs(u)**16
            wing.append([(.731*u,roof-.066+(dy+.066)*roll-.057*u*u-.053*u**8,
                        1.60+(z-1.60)*(1-.24*u*u-.25*u**8)-.053*u*u) for z,dy in sections])
        grid(wing,lambda j,i: paint if i<15 else black,True)
        for end in (wing[0],wing[-1]):
            m.add(end,[tuple(range(len(end)))],black)
        # Brake light pocket, lens and rear wash nozzle.
        for width,y,depth,r,col in [(.255,-.067,1.949,.019,black),(.225,-.066,1.963,.011,red)]:
            pipe([(x,roof+y-.11*x*x,depth-.23*x*x) for x in [width*i/10 for i in range(-10,11)]],r,col)
        for sign in (-1,1):
            pipe([Vector(rail(roofline[j],sign*.936))+Vector((0,.003,.008))
                  for j in range(39,50)],.018,black)
        # Flush blade aerial and a pivoted rear wiper on the curved screen.
        fin=[]
        for rise,width,a,b in [(0,.046,1.043,1.29),(.039,.042,1.08,1.28),
                               (.073,.028,1.155,1.265),(.112,.01,1.232,1.253),(.117,.001,1.24,1.246)]:
            fin.append([(width*cos(tau*j/20),roof+rise-.019,(a+b+(b-a)*sin(tau*j/20))*.5) for j in range(20)])
        grid(fin,paint,True)
        m.bar((.027,1.11,2.033),(.027,1.11,2.092),.029,black,20)
        pipe([(.033,1.11,2.087),(-.042,1.124,2.09),(-.206,1.155,2.056)],.012,black)
        pipe([(x,1.142-.043*x*x,2.068-.238*x*x) for x in [-.464,-.34,-.214,-.075]],.009,black)
    # Cut panels wrapped around the front and rear skins. Tessellate the
    # centre too, rather than spanning a curved grille with one flat polygon.
    def panel(points, sign, mat, lift=.018, bevel=.05, smooth=3):
        x0=sum(x for x,y in points)/len(points)
        y0=sum(y for x,y in points)/len(points)
        line=curve([points[-1]]+points+points[:2],smooth)[smooth:-smooth-1] if smooth>1 else points
        def loop(scale,depth):
            result=[]
            for x,y in line:
                px=x0+(x-x0)*scale
                result.append((px,y0+(y-y0)*scale,face_z(px,sign)+sign*depth))
            return result
        grid([loop(1,lift-.031),loop(1,lift-.004),loop(1-bevel,lift),loop(.66,lift+.002),
              loop(.36,lift+.003),loop(.035,lift+.004)],mat,True)
        m.add(loop(.035,lift+.004),[tuple(range(len(line)))],mat)
    def trim(points, sign, radius, mat, lift=.037):
        pipe([(x,y,face_z(x,sign)+sign*lift) for x,y in curve(points)],radius,mat)
    def paired(points):
        return points+[(-x,y) for x,y in reversed(points)]
    # Grille, kick plate and lower air intake.
    if suv:
        outline=[(.316,.822),(.415,.819),(.484,.764),(.444,.546),(.361,.443),(.24,.432)]
        panel(paired(outline),-1,black,.015)
        trim(paired(outline)+[outline[0]],-1,.017,chrome,.024)
        # Recessed, stepped grille with narrow horizontal satin blades.
        for j in range(4):
            y=.493+j*.081
            width=[.362,.414,.435,.44][j]
            for side in [-1,1]:
                panel([(side*x,h) for x,h in [(.021,y),(.32,y+.003),(width,y+.014),
                       (width-.012,y-.005),(.303,y-.014),(.02,y-.012)]],-1,chrome,.027,.07,2)
            for i in range(-4,5):
                x=.094*i+.018*(j%2)
                if abs(x)<width-.025:
                    trim([(x-.018,y+.015),(x+.003,y+.053),(x+.028,y+.059)],-1,.004,chrome,.023)
        panel(paired([(.455,.401),(.557,.365),(.494,.264),(.19,.246)]),-1,black,.013)
        panel(paired([(.36,.245),(.51,.266),(.553,.34),(.598,.279),(.513,.205),(.226,.194)]),-1,chrome,.024)
        # Floating tailgate garnish and deeply moulded rear valance.
        panel(paired([(.429,.855),(.495,.83),(.471,.772),(.362,.763),(.135,.773)]),1,black,.009)
        panel(paired([(.365,.365),(.599,.418),(.795,.416),(.831,.317),(.74,.22),(.51,.191),(.23,.19)]),1,black,.015)
        panel(paired([(.299,.325),(.449,.345),(.519,.319),(.485,.227),(.419,.212),(.233,.211)]),1,chrome,.027)
        for x in [-.326,-.218,-.109,0.,.109,.218,.326]:
            panel([(x-.028,.295),(x+.028,.295),(x+.022,.248),(x-.022,.248)],1,black,.03,.09,2)
        for sign in (-1,1):
            trim([(sign*x,y) for x,y in [(.408,.389),(.484,.406),(.528,.593),(.548,.763),(.55,.955)]],1,.0025,black,.001)
        # Slim chrome reveal beneath the recessed rear garnish.
        trim([(-.474,.77),(-.288,.759),(0,.764),(.288,.759),(.474,.77)],1,.005,chrome,.021)
        # Raised model lettering on the sculpted band below the emblem.
        letters=[
            [[(.034,.04),(0,.04),(0,0),(.034,0)]],
            [[(0,0),(0,.04),(.031,.04),(.032,.021),(0,.021)],[(.016,.021),(.035,0)]],
            [[(.034,.04),(0,.04),(0,0),(.034,0)],[(0,.02),(.026,.02)]],
            [[(0,.04),(.038,.04)],[(.019,.04),(.019,0)]],
            [[(0,0),(.016,.04),(.022,.04),(.04,0)],[(.009,.014),(.029,.014)]]]
        for j,letter in enumerate(letters):
            for stroke in letter:
                pts=[(x+.108*(j-2)-.018,y+.603) for x,y in stroke]
                for a,b in zip(pts,pts[1:]):
                    m.bar((*a,face_z(a[0],1)-.019),(*b,face_z(b[0],1)-.019),.004,chrome,8)
    else:
        outline=[(.353,.666),(.438,.57),(.54,.348),(.469,.279),(.17,.266)]
        panel(paired(outline),-1,black,.016)
        trim(paired(outline)+[outline[0]],-1,.012,chrome,.025)
        for j in range(5):
            y=.314+j*.053
            width=.473-.027*j
            trim([(-width,y),(0,y-.006),(width,y)],-1,.006,chrome if j==0 else black,.037)
        trim([(-.355,.603),(-.23,.584),(0,.548),(.23,.584),(.355,.603)],-1,.023,chrome)
        trim([(-.45,.779),(0,.756),(.45,.779)],1,.027,chrome)
        panel(paired([(.403,.285),(.582,.268),(.54,.183),(.143,.164)]),1,black,.008)
    # Emblem escutcheons sit above the grille blades and trunk brightwork.
    for sign, h in [(-1,height*.36),(1,height*(.486 if suv else .51))]:
        panel([(.097*cos(i*tau/32),h+.109*sin(i*tau/32)) for i in range(32)],sign,black,.061,.10,1)
    for s in [-1,1]:
        def mirror_pts(points): return [(s*x,y) for x,y in points]
        def optic(x,y,r,zsign=-1):
            for k,col,lift in [(1,chrome,.037),(.85,black,.043),(.71,chrome,.047),(.47,led,.053)]:
                panel([(s*(x+r*k*cos(i*tau/14)),y+r*k*sin(i*tau/14)) for i in range(14)],zsign,col,lift,.17,1)
        if suv:
            # Three faceted optics under a single smoked cover. Each optic
            # has a machined seat, dark surround and a convex fluted lens.
            def bezel(x,y,rx,ry,depth):
                for scale,mat,d in [(1.,chrome,0),(.91,black,.003),(.75,lens,.008)]:
                    pts=[]
                    for j in range(24):
                        a=tau*j/24
                        u,v=cos(a),sin(a)
                        pts.append((x+rx*scale*u/max(.001,abs(u))**.38,y+ry*scale*v/max(.001,abs(v))**.38))
                    panel(mirror_pts(pts),-1,mat,depth+d,.13,1)
            case=[(.494,.726),(.596,.732),(.793,.709),(.807,.648),(.774,.538),
                  (.71,.479),(.557,.486),(.502,.54)]
            panel(mirror_pts(case),-1,black,.016)
            trim(mirror_pts(case+[case[0]]),-1,.006,black,.024)
            for x,y in [(.578,.669),(.696,.66),(.591,.562)]:
                bezel(x,y,.056,.047,.025)
                # Faceted aperture and a recessed iris inside each projector.
                for r,mat,lift in [(.026,chrome,.037),(.022,black,.039),(.014,lens,.041)]:
                    panel(mirror_pts([(x+r*cos(a*tau/18),y+r*sin(a*tau/18))
                                      for a in range(18)]),-1,mat,lift,.12,1)
                # Curved projector highlights inside the machined seats.
                trim(mirror_pts([(x-.027,y+.014),(x,y+.023),(x+.023,y+.016)]),-1,.004,led,.046)
            panel(mirror_pts([(.647,.596),(.712,.6),(.724,.575),(.697,.544),(.644,.546)]),-1,chrome,.025)
            for i in range(4):
                trim(mirror_pts([(.648,.55+.012*i),(.695+.005*i,.552+.012*i)]),-1,.003,black,.031)
            brow=[(.463,.823),(.595,.829),(.785,.826),(.86,.808),(.855,.749),(.762,.75),(.528,.766)]
            panel(mirror_pts(brow),-1,black,.014)
            trim(mirror_pts([(.472,.801),(.626,.804),(.763,.794),(.853,.78)]),-1,.012,led,.025)
            trim(mirror_pts([(.771,.721),(.813,.69),(.809,.611)]),-1,.012,led,.028)
            trim(mirror_pts([(.807,.593),(.783,.526),(.724,.479),(.636,.471)]),-1,.012,led,.028)
            trim(mirror_pts([(.481,.774),(.646,.773),(.77,.763)]),-1,.005,chrome,.022)
            # Rear split light signature, separate reflectors and reversing lens.
            back=[(.434,.944),(.636,.96),(.814,.958),(.872,.913),(.864,.794),
                  (.822,.683),(.734,.64),(.577,.651),(.524,.782),(.449,.806)]
            panel(mirror_pts(back),1,black,.015)
            panel(mirror_pts([(.442,.925),(.632,.943),(.813,.943),(.86,.903),(.848,.846),
                              (.718,.855),(.563,.854),(.449,.838)]),1,red,.021)
            trim(mirror_pts([(.448,.901),(.60,.913),(.768,.913),(.836,.899),(.856,.890),(.866,.890)]),1,.014,red,.032)
            panel(mirror_pts([(.562,.811),(.794,.824),(.825,.79),(.785,.708),(.727,.673),(.608,.677)]),1,red,.022)
            trim(mirror_pts([(.822,.817),(.804,.757),(.766,.705),(.716,.681),(.619,.683)]),1,.013,red,.035)
            panel(mirror_pts([(.584,.793),(.738,.796),(.756,.778),(.721,.749),(.603,.746)]),1,chrome,.031)
            for j in range(5):
                x=.616+j*.022
                trim(mirror_pts([(x,.754),(x+.011,.786)]),1,.003,black,.037)
            trim(mirror_pts([(.55,.946),(.55,.86),(.555,.805)]),1,.0026,black,.032)
            for i in range(6):
                x=.58+i*.038
                trim(mirror_pts([(x,.864),(x+.015,.896)]),1,.0025,black,.026)
            # Fold the outer lens back along the shoulder.
            shoulder=curve([(.857,.889,face_z(.857,1)+.031),(.878,.89,face_z(.878,1)+.03),
                            (.895,.896,1.845),(.90,.9,1.788),(.88,.907,1.704)])
            pipe([(s*x,y,z) for x,y,z in shoulder],.012,red)
            panel(mirror_pts([(.546,.414),(.78,.442),(.811,.406),(.797,.305),(.617,.286)]),-1,black,.012)
            panel(mirror_pts([(.609,.393),(.766,.411),(.753,.353),(.636,.349)]),-1,lens,.022)
            trim(mirror_pts([(.553,.343),(.645,.309),(.765,.316)]),-1,.009,chrome,.028)
            panel(mirror_pts([(.555,.423),(.763,.469),(.797,.416),(.775,.34),(.599,.355)]),1,black,.024)
            trim(mirror_pts([(.59,.401),(.69,.413),(.765,.429)]),1,.014,red,.035)
        else:
            lamp=[(.372,.647),(.473,.707),(.707,.742),(.793,.715),(.73,.572),(.585,.549),(.427,.563)]
            panel(mirror_pts(lamp),-1,black,.02)
            trim(mirror_pts(lamp+[lamp[0]]),-1,.009,chrome,.029)
            for x,y,r in [(.49,.62,.048),(.622,.643,.067)]:
                optic(x,y,r)
                trim(mirror_pts([(x-r,y+.009),(x,y+r),(x+r,y+.009)]),-1,.004,led,.046)
            # Separate the deck lid from the rear quarter and wrap the light bar.
            trim(mirror_pts([(.414,.962),(.428,.836),(.484,.683),(.479,.538),(.433,.464),(.26,.454),(0,.454)]),1,.0026,black,.006)
            trim(mirror_pts([(.469,.824),(.59,.836),(.718,.855),(.783,.872)]),1,.007,chrome,.039)
            trim(mirror_pts([(.71,.593),(.743,.655),(.749,.698)]),-1,.013,amber,.038)
            trim(mirror_pts([(.462,.571),(.62,.564),(.707,.582)]),-1,.008,led,.047)
            tail=[(.388,.837),(.61,.866),(.787,.891),(.79,.767),(.708,.67),(.541,.665),(.425,.726)]
            panel(mirror_pts(tail),1,red,.025)
            trim(mirror_pts(tail+[tail[0]]),1,.007,black,.032)
            trim(mirror_pts([(.446,.787),(.641,.808),(.752,.834)]),1,.016,chrome,.038)
            trim(mirror_pts([(.76,.859),(.786,.866),(.821,.873),(.843,.881)]),1,.024,red,.025)
            trim(mirror_pts([(.526,.734),(.641,.736),(.741,.768)]),1,.012,red,.044)
        x=.66 if suv else .649
        y=.369 if suv else .315
        if not suv: panel(mirror_pts([(x-.103,y+.046),(x+.074,y+.091),(x+.116,y-.051),(x-.082,y-.051)]),-1,black,.012)
        if not suv: optic(x,y,.039)
        if not suv: trim(mirror_pts([(.563,y+.07),(.731,y+.089)]),1,.014,red,.017)
        # Recessed lower valance behind the exhaust tip.
        y=.265 if suv else .23
        panel(mirror_pts([(.492,y+.06),(.61,y+.078),(.694,y+.044),
                          (.685,y-.041),(.603,y-.054),(.501,y-.04)]),1,black,.033)
        # Horizontal slats in the air dam and fascia seams.
        if suv:
            for j in range(1,8):
                trim([(s*.059*j,.283),(s*.059*j,.361)],-1,.008,black,.017)
        else:
            trim(mirror_pts([(.56,.407),(.63,.43),(.741,.444)]),-1,.008,chrome,.02)
    if suv:
        # Blend the lower valance into the rear quarter with a wraparound return.
        for side in (-1,1):
            verts=[]
            for z,yt,yb in [(1.66,.30,.24),(1.74,.332,.223),(1.81,.378,.212),(1.875,.394,.211)]:
                verts.append([(side*(w+dx),yt*(1-f)+yb*f,z) for f,dx in
                              [(0,-.018),(.045,.001),(.24,.005),(.79,.002),(1.,-.024)]])
            grid(verts,black)
        trim([(-.458,.832),(0,.827),(.458,.832)],1,.008,red,.019)
