"""Run with Blender --background --factory-startup --python modeling/airframe.py."""
import bpy, math, os, sys, hashlib
from pathlib import Path
source_hash=hashlib.sha256(Path(__file__).read_bytes()).hexdigest()
# The fictional AT-44 is a high-wing express carrier built around the same
# roller floor and port sill. Both variants share the ground service geometry.
atlas='--atlas' in sys.argv
engine_height=4.65 if atlas else 2.32
from math import cos, sin, pi
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
palette = {}
def mat(color):
    if color not in palette:
        m=bpy.data.materials.new(color)
        m.diffuse_color=tuple((int(color[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
        m.metallic=.38 if color in (metal,steel) else .09
        m.roughness=.35
        if color=='afb8bf': m.metallic=.8; m.roughness=.19
        palette[color]=m
    return palette[color]

white, ink, orange, metal, glass, rubber, steel='ecf1f4','16304b','ff652e','a9b5c0','102231','191d26','566472'
if atlas:
    white, ink, orange='d2e7e7','134049','32d5b8'
def v(p): return Vector((p[0],-p[2],p[1]))
def mesh(name, vertices, faces, color, smooth=False):
    m=bpy.data.meshes.new(name)
    m.from_pydata([v(p) for p in vertices],[],faces)
    m.update()
    obj=bpy.data.objects.new(name,m)
    bpy.context.collection.objects.link(obj)
    m.materials.append(mat(color))
    for f in m.polygons: f.use_smooth=smooth
    return obj

def box(p,d,c):
    x,y,z=p
    a,b,k=[n/2 for n in d]
    return mesh("panel",[(x+i*a,y+j*b,z+l*k) for l in (-1,1) for j in (-1,1) for i in (-1,1)],
        [(0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)],c)

def rod(a,b,r,c,n=16):
    # Build in place so hundreds of small fittings need no context operators.
    axis=(Vector(b)-Vector(a)).normalized()
    u=axis.orthogonal().normalized()
    w=axis.cross(u)
    ring=[(u*cos(j*2*pi/n)+w*sin(j*2*pi/n))*r for j in range(n)]
    obj=mesh('tube',[Vector(end)+off for end in (a,b) for off in ring],
        [(j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n)]+[tuple(reversed(range(n))),tuple(range(n,2*n))],c)
    for i in range(n): obj.data.polygons[i].use_smooth=True

def skin(stations,col,lo=-pi,hi=pi,n=64):
    verts=[]
    for x,y,r,h in stations:
        for j in range(n+1):
            t=lo+(hi-lo)*j/n
            verts.append((x,y+h*sin(t),r*cos(t)))
    faces=[]
    for i in range(len(stations)-1):
        for j in range(n):
            k=i*(n+1)+j
            faces.append((k,k+n+1,k+n+2,k+1))
    return mesh("shell",verts,faces,col,True)

# Station offsets from the main deck door, in metres.
stations=[(-11.93,4.22,.03,.04),(-11.71,4.21,.43,.4),(-11.47,4.18,.78,.69),
 (-10.94,4.1,1.19,1.02),(-10.1,4.07,1.57,1.37),(-9.38,4.18,1.83,1.71),
 (-8.4,4.43,2.12,2.15),(-7.4,4.56,2.3,2.48),(-6.3,4.56,2.43,2.62),
 (-5.1,4.56,2.515,2.705),(-1.70,4.56,2.515,2.705),(1.70,4.56,2.515,2.705),
 (26,4.56,2.515,2.705),(29,4.63,2.43,2.63),(32,4.98,2.1,2.28),
 (36,5.49,1.55,1.77),(40,5.97,.82,1.15),(42.9,6.22,.25,.48),(43.01,6.23,.02,.04)]
if atlas:
    stations[:6]=[(-11.3,4.15,.04,.04),(-11.16,4.15,.61,.55),(-10.98,4.14,.92,.84),
        (-10.62,4.1,1.39,1.15),(-10.12,4.13,1.63,1.34),(-9.38,4.18,1.85,1.77)]
    stations[12:]=[(24.8,4.56,2.515,2.705),(26.5,4.89,2.43,2.38),
        (28.8,5.63,2.19,1.91),(31.2,6.29,1.72,1.37),(33.6,6.89,.94,.86),
        (35.9,7.13,.24,.39),(36.16,7.14,.04,.058)]
# Monotone Hermite loft keeps the cylinder straight and rounds the radome.
def slope(i,d):
    def secant(j):
        a,b=stations[j:j+2]
        return (b[d]-a[d])/(b[0]-a[0])
    if i==0: return secant(0)
    if i==len(stations)-1: return secant(i-1)
    a,b=secant(i-1),secant(i)
    return 2*a*b/(a+b) if a*b>0 else 0

def section(i,t):
    a,b=stations[i:i+2]
    dx=b[0]-a[0]
    return (a[0]+dx*t,)+tuple(a[d]+(b[d]-a[d])*t*t*(3-2*t)+
        dx*t*(1-t)*((1-t)*slope(i,d)-t*slope(i+1,d)) for d in (1,2,3))

def loft(start,end):
    result=[]
    for i in range(start,end):
        count=1 if 9<=i<=11 else 6
        result.extend(section(i,j/count) for j in range(count))
    return result+[stations[end]]

for lo,hi,col in [(-pi,-2.74,white),(-2.74,-.42,ink),(-.42,-.35,orange),(-.35,-.088844,white),(-.088844,1.0165,white),(1.0165,pi,white)]:
    for start,end in ([(0,10),(11,18)] if lo==-.088844 else [(0,18)]):
        skin(loft(start,end),col,lo,hi,max(3,round((hi-lo)*18)))

def surface(x,t,side,offset=.014):
    i=next(j for j in range(len(stations)-1) if stations[j+1][0]>=x)
    _,y,r,h=section(i,(x-stations[i][0])/(stations[i+1][0]-stations[i][0]))
    return (x,y+(h+offset)*sin(t),side*(r+offset)*cos(t))

# Each windscreen corner has its own station and polar angle. Keep the
# central post upright and carry the lower sill back under the side glass.
for side in (-1,1):
    for x0,x1,a0,a1,dx0,dx1,b0,b1 in [
        (-9.94,-9.25,1.545,.889,.63,.51,1.548,.981),
        (-9.19,-8.53,.866,.616,.49,.32,.95,.764),
        (-8.47,-7.68,.605,.451,.30,.10,.753,.641)]:
        pts=[]
        faces=[]
        for k in range(11):
            f=k/10
            for j in range(6):
                u=j/5
                x=(1-f)*(x0+dx0*u)+f*(x1+dx1*u)
                angle=(1-u)*((1-f)*a0+f*a1)+u*((1-f)*b0+f*b1)
                pts.append(surface(x,angle,side,.024))
            if k:
                for j in range(5):
                    l=(k-1)*6+j
                    faces.append((l,l+1,l+7,l+6))
        mesh('windscreen',pts,faces,glass,True)
        for j in (0,5):
            for k in range(10): rod(pts[6*k+j],pts[6*(k+1)+j],.022,steel,8)
        for k in (0,10):
            for j in range(5): rod(pts[6*k+j],pts[6*k+j+1],.021,steel,8)
    # Radome break, static ports and pitot probes
    for j in range(48):
        a=-pi/2+j*pi/48
        rod(surface(-10.52,a,side,.005),surface(-10.52,a+pi/48,side,.005),.009,steel,6)
    for x,t in [(-9.54,.32),(-9.22,.20)]:
        a=surface(x,t,side,.01)
        b=surface(x-.078,t,side,.165)
        rod(a,b,.031,steel,8)
        rod(b,(b[0]-.21,b[1],b[2]),.016,metal,8)

# Interior liner and tracks.
skin([(x,y,r-.09,h-.09) for x,y,r,h in stations[9:13]],'535e6c',1.0165,pi+.1)
box((10,4.22,0),(29,.12,4.92),'535e6c')
# End liners use the same interior curvature as the frames. Keep the
# forward camera on the cargo side of the bulkhead.
for x,sign in [(-4.42,1),(22.85,-1)]:
    outline=[(x,4.56+2.562*sin(i*pi/32),2.393*cos(i*pi/32)) for i in range(33)]
    outline+=[(x,4.28,-2.39),(x,4.28,2.39)]
    mesh("liner",outline,[tuple(range(len(outline)))[::sign]],'535e6c')
    for k in range(-4,5):
        z=k*.48
        top=4.56+2.55*math.sqrt(1-(z/2.39)**2)
        box((x+sign*.033,(4.28+top)/2,z),(.06,top-4.28,.045),steel)
    for h in [4.5,5.46,6.33]:
        span=4.66*math.sqrt(1-((h-4.56)/2.56)**2)
        box((x+sign*.09,h,0),(.06,.072,span),ink)
    box((x+sign*.132,5.47,.81),(.043,2.09,.97),steel)
    box((x+sign*.158,5.47,.81),(.024,1.96,.89),metal)
    box((x+sign*.18,5.53,.54),(.047,.043,.21),ink)
    box((x+sign*.16,6.62,.81),(.078,.088,.67),orange)
    for i in range(6):
        box((x+sign*.081,4.89+i*.058,-.68),(.05,.035,.65),rubber)

for z in (-1.55,-.83,0,.83,1.55):
    box((10,4.277,z),(29,.01,.13),metal)
for i in range(38):
    x=-4+i*.76
    for z in (-1.5,1.5): box((x,6.53,z),(.055,.08,.09),white)
    box((x,5.49,-2.22),(.065,1.46,.06),steel)
for x in (-1.70,1.70):
    for k in range(16):
        def frame(t): return (x,4.56+2.705*sin(t),2.515*cos(t))
        rod(frame(-.088844+k*1.10534/16),frame(-.088844+(k+1)*1.10534/16),.036,metal,8)
# Powered ball mat at the turn and longitudinal paired roller tracks.
# Machined transfer table. The spherical crowns meet the roller tangent
# plane at y=4.320. Rings and rails sit lower, clear of the pallet base.
def socket(x,z):
    n=10
    around=[(cos(i*2*pi/n),sin(i*2*pi/n)) for i in range(n)]
    def ring(r,y):
        return [(x+r*u,y,z+r*v) for u,v in around]
    faces=[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)]
    mesh('socket',ring(.069,4.287)+ring(.053,4.295),faces,steel)
    points=ring(.0418,4.289)+ring(.0325,4.3068)+ring(.017,4.3165)+[(x,4.32,z)]
    cap=[(i+2*n,3*n,(i+1)%n+2*n) for i in range(n)]
    mesh('transfer bearing',points,faces+[tuple(j+n for j in f) for f in faces]+cap,'afb8bf',True)
for i in range(13):
    for j in range(13):
        x=(i-6)*.25
        z=(j-6)*.31
        box((x,4.282,z),(.147,.012,.147),rubber)
        socket(x,z)
for x in [1.76+i*.31 for i in range(37)]:
    for z in [-1.44,-.72,.72,1.44]:
        box((x,4.286,z),(.155,.014,.27),ink)
        rod((x,4.275,z-.108),(x,4.275,z+.108),.045,metal,8)
for k in range(14):
    x=1.95+1.28*k
    for z in (-1.77,1.77):
        box((x,4.393,z),(.28,.145,.085),orange)
box((0,4.28,2.49),(3.40,.08,.2),orange)
def foil(sections,c,vertical=False,detail=False):
    # Rounded leading edge, camber and a sharp trailing edge.
    profile=[(0,0),(.005,.23),(.018,.414),(.05,.63),(.13,.887),(.25,1),
             (.4,.929),(.65,.6),(.82,.323),(1,0),(.82,-.124),(.65,-.25),
             (.4,-.409),(.2,-.47),(.09,-.39),(.04,-.3),(.012,-.171)]
    pts=[]
    for z,x,y,chord,h in sections:
        for f,g in profile:
            p=(x+f*chord,y+g*h,z)
            pts.append((p[0],z,p[1]) if vertical else p)
    faces=[]
    count=len(profile)
    for i in range(len(sections)-1):
        for j in range(count):
            k=i*count+j
            l=i*count+(j+1)%count
            faces.append((k,l,l+count,k+count))
    faces.append(tuple(range(len(pts)-count,len(pts))))
    # Profile winds clockwise. Vertical surfaces also interchange two axes.
    if (sections[-1][0]>sections[0][0]) != vertical:
        faces=[f[::-1] for f in faces]
    obj=mesh("airfoil",pts,faces,c,True)
    obj.data.polygons[-1].use_smooth=False
    for edge in obj.data.edges:
        if all(k%count==9 for k in edge.vertices): edge.use_edge_sharp=True
    if not detail: return
    def station(distance):
        for a,b in zip(sections,sections[1:]):
            if distance<=abs(b[0]):
                t=(distance-abs(a[0]))/(abs(b[0])-abs(a[0]))
                return tuple(u+(v-u)*t for u,v in zip(a,b))
    def point(d,j):
        z,x,y,chord,h=station(d)
        f,g=profile[j]
        return (x+chord*f,y+h*g,z)
    # Leading-edge slat breaks, spoiler and flap hinges follow the wing skin.
    spans=sorted({3.,5.4,9.25,12.4,15.4,18.4,21.1,abs(sections[-1][0])-.32,
                  *[abs(row[0]) for row in sections[1:-1]]})
    for u,w in zip(spans,spans[1:]):
        for j in (4,7,8,11,14):
            rod(point(u,j),point(w,j),.011,steel,5)
        for j in (0,1,2,3,7,8,9,10):
            rod(point(w,j),point(w,j+1),.009,steel,5)
    for d in (5.25,10.6,14.55,18.25):
        z,x,y,chord,h=station(d)
        end=x+chord
        scale=chord**.5*.43
        housing=skin([(end+dx*scale,y-.24*h+dy*scale,r*scale,r*scale*1.17)
            for dx,dy,r in [(-1.91,.1,.023),(-1.1,-.04,.17),(-.33,-.084,.195),
                            (.28,-.12,.163),(.91,-.149,.069),(1.14,-.16,.012)]],metal,n=12)
        housing.location.y=-z
        rod((end+.29*scale,y-.12*scale-.24*h,z),
            (end+.32*scale,y-.12*scale-.24*h,z),.167*scale,steel,12)

def tail_paint(side):
    # Map the insignia over the actual fin profile. Both banks taper to the
    # trailing edge, so flat decals would float above the starboard surface.
    y0,x0,c0,h0,y1,x1,c1,h1 = ((9.1,28.4,7.2,.51,15.36,31.05,4.71,.28) if atlas
        else (8.,33.,8.3,.4,15.85,40.1,2.91,.16))
    bank=([(0,0),(.005,.23),(.018,.414),(.05,.63),(.13,.887),(.25,1),
           (.4,.929),(.65,.6),(.82,.323),(1,0)] if side>0 else
          [(0,0),(.012,.171),(.04,.3),(.09,.39),(.2,.47),(.4,.409),(.65,.25),(.82,.124),(1,0)])
    def line(u,t,offset):
        x=x0+(x1-x0)*t
        chord=c0+(c1-c0)*t
        w=next(i for i in range(1,len(bank)) if u<=bank[i][0])
        a,b=bank[w-1:w+1]
        z=a[1]+(u-a[0])*(b[1]-a[1])/(b[0]-a[0])
        return x+chord*u,y0+(y1-y0)*t,side*(z*(h0+(h1-h0)*t)+offset)
    def stripe(runs,color,offset=.021):
        points=[]
        faces=[]
        for j,(start,end) in enumerate(zip(runs,runs[1:])):
            for n in range(9):
                t,left,right=(a+(b-a)*n/8 for a,b in zip(start,end))
                for k in range(10):
                    points.append(line(left+(right-left)*k/9,t,offset))
                    if n and k:
                        i=len(points)-1
                        face=(i-11,i-10,i,i-1)
                        faces.append(face if side>0 else face[::-1])
        mesh("fin paint",points,faces,color,True)
    # Three climbing trails form a wing. The leading points meet a
    # four-point star cut out in the airline's white.
    stripe([(.055,.045,.088),(.34,.22,.475),(.595,.30,.664)],orange)
    stripe([(.17,.047,.062),(.373,.131,.192),(.575,.18,.268)],white)
    stripe([(.337,.038,.052),(.586,.089,.148)],orange)
    stripe([(.472,.479,.486),(.663,.426,.565),(.705,.122,.832),
            (.746,.428,.569),(.961,.493,.501)],white,.04)
    stripe([(.015,.849,.855),(.973,.849,.858)],steel)

def hull_paint(side):
    # Wrap a tapered sweep from the belly stripe into the rear body.
    start=21.6 if atlas else 24.9
    end=31.7 if atlas else 37.1
    for lo,hi,color in [(0.,.78,ink),(.78,.89,white),(.89,1.,orange)]:
        points=[]
        faces=[]
        for j in range(33):
            t=j/32
            x=start+(end-start)*t
            arc=t*t*(1.14-.48*t)
            for k in range(11):
                u=lo+(hi-lo)*k/10
                angle=-.43+arc+(.08+.98*t*t)*u
                points.append(surface(x,angle,side,.019))
                if j and k:
                    a=len(points)-1
                    face=(a-12,a-1,a,a-11)
                    faces.append(face if side>0 else face[::-1])
        mesh("sweep",points,faces,color,True)
    # Small fleet mark below the cockpit and an inspection panel.
    for j in range(3):
        x=-6.94+j*.184
        mark=[surface(x+dx+u*.17,.044+u*(.155-.022*j),side,.018)
              for u,dx in [(0,0),(0,.102),(1,.102),(1,0)]]
        mesh("forward mark",mark,[(0,1,2,3) if side>0 else (3,2,1,0)],orange if j==0 else ink)
    for x in (3.04,22.19):
        for a in (-.27,-.136):
            rod(surface(x,a,side),surface(x+.43,a,side),.008,steel,6)
        for f in (x,x+.43):
            rod(surface(f,-.27,side),surface(f,-.136,side),.008,steel,6)
        rod(surface(x+.13,-.181,side,.02),surface(x+.3,-.181,side,.02),.014,steel,6)

def tail(proxy=False):
    if atlas:
        foil([(6.4,24.2,0,11.4,.67),(9.1,28.4,0,7.2,.51),(15.36,31.05,0,4.71,.28)],ink,True)
        foil([(15.36,31.05,0,4.71,.28),(15.74,31.28,0,4.48,.25)],ink if proxy else orange,True)
    else:
        foil([(6.4,30,0,11,.44),(8,33,0,8.3,.4),(15.85,40.1,0,2.91,.16)],ink,True)
        foil([(15.85,40.1,0,2.91,.16),(16.12,40.36,0,2.65,.13)],ink if proxy else orange,True)

def surfaces(s,proxy=False):
    if atlas:
        foil([(s*.76,6.55,6.91,12.4,1.21),(s*8.,9.21,7.13,8.16,.81),
              (s*19.6,13.08,6.58,4.8,.39),(s*24.6,15.6,6.18,2.98,.22)],ink if proxy else metal,detail=not proxy)
        foil([(s*.14,29.6,14.81,7.1,.52),(s*9.4,33.87,15.19,1.91,.16)],ink if proxy else white)
        foil([(6.16,15.64,24.48*s,2.87,.12),(7.76,17.,25.16*s,1.12,.078)],ink if proxy else orange,True)
        # Long fairings carry the bogies outside the pressurised freight floor.
        fairing=skin([(x,h,r,v) for x,h,r,v in [(9.5,3.11,.06,.09),(11.65,2.93,1.36,.65),
            (13.9,2.91,1.95,.97),(16.6,2.94,2.13,1.08),(19.54,3.17,1.39,.68),(23.1,3.63,.05,.057)]],
            ink,n=14 if proxy else 36)
        fairing.location.y=-3.53*s
    else:
        foil([(s*1.6,6.1,3.3,12.2,1.05),(s*7.9,9.53,3.9,7.15,.68),
              (s*22.5,17.3,5.3,3,.22),(s*23.785,18.82,5.46,1.58,.13)],ink if proxy else metal,detail=not proxy)
        foil([(s*.8,32.8,6.1,7.53,.49),(s*9.31,38.86,7.65,1.8,.14)],ink if proxy else white)

tail()
for s in (-1,1):
    surfaces(s)
    tail_paint(s)
    hull_paint(s)
    # Turbofan, nacelle, intake ring, blades and exhaust.
    z=7.92*s
    y=engine_height
    foil([(y+.68,7.8,z,5.8,.34),(7.27 if atlas else 4.34,8.65,z,4.27,.21)],metal,True)
    for pairs,col in [([(6.74,1.21),(6.75,1.29),(6.8,1.365),(6.87,1.41),(7.0,1.45)],metal),
                      ([(7,1.45),(7.29,1.48),(8.36,1.51),(9.68,1.42),(10.05,1.36)],white),
                      ([(10.05,1.36),(10.15,1.15),(9.72,1.11)],steel),([(9.81,.97),(12,.73),(12.19,.55)],metal),
                      ([(6.74,1.21),(6.755,1.18),(6.84,1.146),(7.07,1.13),(7.55,1.09)],steel),
                      ([(7,1.453),(7.021,1.456)],steel),([(8.35,1.514),(8.368,1.514)],steel),
                      ([(9.63,1.427),(9.695,1.422)],steel),([(10.039,1.366),(10.071,1.341)],metal),
                      ([(6.939,.007),(6.974,.091),(7.18,.256),(7.36,.342),(7.51,.351)],rubber)]:
        obj=skin([(x,y,r,r) for x,r in pairs],col)
        obj.location.y=-z
    rod((7.54,y,z),(7.65,y,z),1.12,'080c12',48)
    # Twisted fan blades with overlapping roots and polished leading edges.
    for j in range(32):
        pts=[]
        faces=[]
        for k in range(9):
            f=k/8
            radius=.31+.822*f
            t=j*pi/16+.36*f*f-.12*f
            for u in (0,.09,.17,.23):
                a=t+u
                pts.append((7.32+.14*f+.67*u-.042*sin(u*pi/.23),y+cos(a)*radius,z+sin(a)*radius))
            if k:
                idx=(k-1)*4
                rod(pts[idx],pts[idx+4],.006,metal,5)
                for h in range(idx,idx+3): faces.append((h,h+4,h+5,h+1))
        mesh('fan',pts,faces,steel,True)
    def spiral(i):
        r=.012+i*.0039
        x=6.933+.035*min(1,r/.091)+max(0,r-.091)*1.248
        return (x,y+cos(i*.129)*r,z+sin(i*.129)*r)
    for i in range(62): rod(spiral(i),spiral(i+1),.016,white,6)
    for t in (-.51,.57,2.56,3.64):
        for x1,x2,r1,r2 in [(7.01,7.29,1.45,1.48),(7.29,8.36,1.48,1.51),(8.36,9.68,1.51,1.42)]:
            rod((x1,y+sin(t)*r1,z+cos(t)*r1),(x2,y+sin(t)*r2,z+cos(t)*r2),.009,steel,6)
    for i in range(4):
        x=7.26+i*.3
        box((x,y-.72,z+s*(1.295+.01*i)),(.13,.065,.04),metal)
    # Follow the forward nacelle curvature with three painted flashes.
    for i in range(3):
        pts=[]
        faces=[]
        for j in range(11):
            u=j/10
            for dx in (0,.119):
                x=7.41+i*.189+dx+.244*u
                a=-.25+.465*u
                r=1.49+.028*(x-7.29)
                pts.append((x,y+r*sin(a),z+s*r*cos(a)))
            if j:
                k=j*2
                face=(k-2,k-1,k+1,k)
                faces.append(face if s>0 else face[::-1])
        mesh("nacelle mark",pts,faces,orange if i==0 else ink,True)
    for i in range(10):
        a=-.45+i*.1
        r=1.505
        rod((8.245,y+r*sin(a),z+s*r*cos(a)),(8.245,y+(r+.009)*sin(a),z+s*(r+.009)*cos(a)),.018,steel,6)
    # Curved tire shoulders, recessed wheel well, exposed brake hub and bolts.
    def wheel(x,h,z,width,side):
        profile=[(-.5,.51),(-.49,.78),(-.422,.945),(-.34,.99),(-.29,1.)]
        for pos in (-.21,-.07,.07,.21):
            profile.extend([(pos-.022,1.),(pos-.012,.975),(pos+.012,.975),(pos+.022,1.)])
        profile+=[(.29,1.),(.34,.99),(.422,.945),(.49,.78),(.5,.51)]
        verts=[(x+h*r*cos(j*pi/18),h+h*r*sin(j*pi/18),z+width*u) for u,r in profile for j in range(36)]
        faces=[]
        for i in range(len(profile)-1):
            for j in range(36):
                a=i*36+j
                b=i*36+(j+1)%36
                faces.append((a,b,b+36,a+36))
        mesh("tire",verts,faces,rubber,True)
        for depth,size,col in [(.51,.545,metal),(.517,.45,steel),(.53,.32,metal),(.58,.167,steel),(.592,.09,metal)]:
            rod((x,h,z-width*depth),(x,h,z+width*depth),size*h,col,24)
        for j in range(10):
            a=j*pi/5
            for radius,depth,r,col in [(.398,.51,.044,rubber),(.247,.528,.033,steel)]:
                u=x+radius*h*cos(a)
                w=h+radius*h*sin(a)
                rod((u,w,z+side*width*depth),(u,w,z+side*width*(depth+.019)),h*r,col,8)
    # Twin main bogies
    for x in (14.58,16.44):
        for k in (-.53,.53):
            z=s*4.65+k
            wheel(x,.64,z,.46,1 if k>0 else -1)
        rod((x,.64,s*4.65-.53),(x,.64,s*4.65+.53),.16,steel)
    rod((14.5,.64,s*4.65),(16.5,.64,s*4.65),.19,metal)
    rod((15.5,.64,s*4.65),(15.25,3.55,s*4.65),.18,metal)
    rod((15.5,1.1,s*4.65),(13.4,3.35,s*3.1),.09,steel)
    wheel(-7.25,.45,s*.25,.3,s)
    for h,r in [(.51,.095),(.84,.12),(1.11,.081),(1.38,.139),(1.49,.16),(1.86,.151)]:
        rod((-7.25,h,0),(-7.25,h+.08,0),r,steel)
    rod((-7.25,.45,s*.27),(-7.25,.45,0),.098,metal)
    rod((-7.25,1.23,s*.11),(-7.01,1.04,s*.12),.036,steel)
    rod((-7.01,1.04,s*.12),(-7.25,.82,s*.1),.036,metal)
    box((-7.2,1.978,s*.32),(.91,.51,.049),white)
    box((-7.2,1.711,s*.32),(.93,.031,.059),steel)
    rod((-7.25,1.42,s*.09),(-6.15,2.27,s*.42),.065,metal)
    for i in range(5):
        rod((15.5-.052*i,.96+i*.51,s*4.65),(15.49-.052*i,1.06+i*.51,s*4.65),.227,steel)
    rod((15.41,1.56,s*4.78),(15.93,1.94,s*4.76),.069,steel)
    rod((15.93,1.94,s*4.76),(15.3,2.43,s*4.78),.07,metal)
    rod((15.45,1.61,s*4.65),(16.45,3.29,s*3.4),.085,metal)
    box((15.33,2.82,s*5.41),(2.16,1.22,.049),white)
rod((-7.25,.45,0),(-7.25,2.5,0),.105,metal)
rod((-7.25,1.1,0),(-6.15,2.27,0),.076,metal)

# Join for one draw per material. Both sides of the sheet metal are visible.
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
bpy.ops.object.join()
obj=bpy.context.object
obj["airframe_sha256"]=source_hash
obj.name='Aster AT-44' if atlas else 'Aster 763F'
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath("atlas.glb" if atlas else "freighter.glb"),export_format='GLB',export_yup=True,export_extras=True)

# A separate low-cost silhouette for the game's directional shadow passes.
# Keep the open doorway and all lifting surfaces. The main file stays portable.
bpy.ops.object.select_all(action='DESELECT')
obj.hide_set(True)
for lo,hi in [(-pi,-.088844),(-.088844,1.0165),(1.0165,pi)]:
    spans=[(0,10),(11,18)] if lo==-.088844 else [(0,18)]
    for i,j in spans:
        skin(stations[i:j+1],ink,lo,hi,max(4,round((hi-lo)*4)))
tail(True)
box((10,4.22,0),(29,.12,4.92),ink)
for s in (-1,1):
    surfaces(s,True)
    rod((6.79,engine_height,s*7.92),(10.13,engine_height,s*7.92),1.45,ink)
    rod((10.13,engine_height,s*7.92),(12.14,engine_height,s*7.92),.81,ink)
    rod((15.5,.64,s*4.65),(15.25,3.55,s*4.65),.18,ink,8)
    for x in (14.58,16.44):
        rod((x,.64,s*4.65-.74),(x,.64,s*4.65+.74),.64,ink,12)
rod((-7.25,.45,0),(-7.25,2.5,0),.105,ink,8)
rod((-7.25,.45,-.4),(-7.25,.45,.4),.45,ink,12)
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
bpy.ops.object.join()
shadow=bpy.context.object
shadow["airframe_sha256"]=source_hash
shadow.name="Shadow hull"
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath("atlas_shadow.glb" if atlas else "airframe_shadow.glb"),export_format='GLB',export_yup=True,export_extras=True,use_selection=True)
