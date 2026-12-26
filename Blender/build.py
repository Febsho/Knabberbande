"""Blender 4.3: blender -b -t 3 -P Blender/build.py. Dimensions in game coordinates (Y up)."""
import bpy,bmesh,os,random,sys
from math import *
from mathutils import Vector,Matrix
from pathlib import Path
src=Path(__file__).resolve().parent
out=src.parent/'GodotGame'/'Models'
out.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
V=Vector
def xyz(p):return V((p[0],-p[2],p[1]))
X,Y,Z=[V(v) for v in [(1,0,0),(0,1,0),(0,0,1)]]
D='192338';S='526784';M='abc7db';W='f9f0d9';K='101424';G='ffb322';R='f24836';B='20c6be';L='81ffff';P='fa8e96';A='fb7132';T='653930'
colors=[R,B,G,'9461da','2786ee','f9689b','81ba41','ff8223']
mats={}
def material(h):
 if h in mats:return mats[h]
 c=tuple((int(h[i:i+2],16)/255)**2.2 for i in [0,2,4])+(1,)
 m=bpy.data.materials.new({'ffbf27':'Curd',A:'Signal',D:'Midnight',S:'Gunmetal',M:'Titanium',G:'Honey',W:'Bone',L:'Ion',K:'Rubber'}.get(h,h))
 m.use_nodes=True;m.diffuse_color=c
 bs=m.node_tree.nodes.get('Principled BSDF').inputs
 bs['Base Color'].default_value=c;bs['Roughness'].default_value=.31 if h in colors+[M,S,G,W,D] else .55
 bs['Metallic'].default_value=.53 if h in [M,S] else .09
 if h==L:bs['Emission Color'].default_value=c;bs['Emission Strength'].default_value=1.2
 mats[h]=m;return m
assets=[]
def start(name):
 global col,key,parts
 key=name;parts=[]
 col=bpy.data.collections.new(name);sc.collection.children.link(col)
 joint('Hull')
def joint(label,origin=(0,0,0)):
 global group
 group=[label,origin,[],[],[],[]];parts.append(group)
def add(c,vs,fs,smooth=True):
 _,o,p,f,m,t=group
 n=len(p);p.extend([xyz(V(v)-V(o)) for v in vs]);f.extend([tuple(n+i for i in face) for face in fs]);m.extend([c]*len(fs));t.extend([smooth]*len(fs))
def axis(a):
 a=V(a).normalized();u=a.cross(Z if abs(a.z)<.95 else X).normalized()
 return u,a.cross(u),a
def loft(c,p,profile,a=Y,n=32,smooth=True):
 u,v,a=axis(a);vs=[];fs=[]
 for j,row in enumerate(profile):
  h,r=row[:2];d=row[2] if len(row)>2 else r;off=row[3] if len(row)>3 else 0
  for i in range(n):
   t=tau*i/n;vs.append(V(p)+a*h+u*(max(r,.0001)*cos(t))+v*(max(d,.0001)*sin(t))+Z*off)
   k=j*n+i;q=j*n+(i+1)%n
   if j:fs.append((k-n,q-n,q,k))
 fs.extend([tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))])
 add(c,vs,fs,smooth)
def ball(c,x,y,z,w,h=None,d=None,n=20):
 h=h or w;d=d or w
 loft(c,(x,y,z),[(h*sin(t),w*cos(t),d*cos(t)) for t in [-pi/2+i*pi/12 for i in range(13)]],n=n)
def cyl(c,x,y,z,r,h,a=Y,n=24,top=None):
 b=min(r*.13,h*.18,.048);r2=r if top==None else top
 loft(c,(x,y,z),[(-h/2,r-b),(-h/2+b*.28,r-b*.28),(-h/2+b,r),(h/2-b,r2),(h/2-b*.28,r2-b*.28),(h/2,r2-b)],a,n)
def ring(c,p,r,b,a=Y,n=32):
 loft(c,p,[(sin(tau*j/10)*b,r+b*cos(tau*j/10)) for j in range(11)],a,n)
 # remove overlapping caps
 for l in group[3:]:del l[-2:]
def box(c,x,y,z,w,h,d,b=.05,rot=0,a=Y):
 bm=bmesh.new();bmesh.ops.create_cube(bm,size=1)
 for v in bm.verts:v.co.x*=w;v.co.y*=h;v.co.z*=d
 if b:bmesh.ops.bevel(bm,geom=list(bm.edges),offset=min(b,min(w,h,d)*.465),segments=3,affect='EDGES')
 bm.verts.index_update();bm.verts.ensure_lookup_table()
 mat=Matrix.Rotation(rot,3,a)
 add(c,[V((x,y,z))+mat@v.co for v in bm.verts],[[v.index for v in f.verts] for f in bm.faces],bool(b));bm.free()
def pipe(c,points,r,n=10):
 pts=list(map(V,points));vs=[];fs=[];u=None
 for i,p in enumerate(pts):
  a=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
  u=axis(a)[0] if u==None else (u-u.dot(a)*a).normalized();v=a.cross(u)
  for j in range(n):
   t=j*tau/n;vs.append(p+(u*cos(t)+v*sin(t))*(r[i] if isinstance(r,list) else r))
   k=i*n+j;l=i*n+(j+1)%n
   if i:fs.append((k-n,l-n,l,k))
 fs.extend([tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))])
 add(c,vs,fs)
def finish(before=None):
 objs=[]
 for name,p,vs,fs,ms,sm in parts:
  if not fs:continue
  mesh=bpy.data.meshes.new(key+'_'+name)
  mesh.from_pydata(vs,[],fs)
  palette=list(dict.fromkeys(ms))
  for c in palette:mesh.materials.append(material(c))
  for i,f in enumerate(mesh.polygons):f.material_index=palette.index(ms[i]);f.use_smooth=sm[i]
  bm=bmesh.new();bm.from_mesh(mesh)
  bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
  for e in bm.edges:
   if e.is_manifold and e.calc_face_angle()>1.05:e.smooth=False
  bm.to_mesh(mesh);bm.free()
  obj=bpy.data.objects.new(name+'_'+key,mesh);col.objects.link(obj)
  obj.location=xyz(p);objs.append(obj)
  if key!='Cheese' and not key.startswith('Mouse'):
   mod=obj.modifiers.new('Weighted highlights','WEIGHTED_NORMAL');mod.keep_sharp=True
 if before:before(objs)
 bpy.ops.object.select_all(action='DESELECT')
 for ob in objs:ob.select_set(True)
 bpy.context.view_layer.objects.active=objs[0]
 bpy.ops.export_scene.gltf(filepath=str(out/(key+'.glb')),export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_animations=False,export_cameras=False,export_lights=False)
 assets.append((key,objs))
 print('Exported',key,flush=True)
def save():
 for i,(name,obs) in enumerate(assets):
  if i>=46:
   for ob in obs:ob.location+=V(((i-48)*110,168,0)) if i<51 else V((((i-51)%6-2.5)*34,-60-((i-51)//6)*40,0))
   continue
  for ob in obs:ob.location+=xyz(((i%6-2.5)*7,0,-(i//6)*7)) if i<36 else xyz(((i-36)%5*38-76,0,-60-(i-36)//5*36))
 bpy.ops.object.select_all(action='DESELECT')
 for screen in bpy.data.screens:
  for area in screen.areas:
   if area.type=='VIEW_3D':
    v=area.spaces.active;v.region_3d.view_distance=19;v.region_3d.view_location=V((0,0,1.3));v.region_3d.view_rotation=Matrix.Rotation(1.33,3,'X').to_quaternion();v.shading.color_type='MATERIAL';v.overlay.show_floor=False
    v.shading.show_cavity=True;v.shading.cavity_type='WORLD';v.shading.light='STUDIO'
 bpy.context.preferences.filepaths.save_version=0
 bpy.ops.wm.save_as_mainfile(filepath=str(src/'Knabberbande.blend'),compress=True)
def pilot(i):
 # Parts named Skin, Eye, Pupil, Brow, Ear, Tooth, Paw, Foot and Tail are animated by GodotGame/MouseRig.gd.
 start('Mouse'+str(i))
 fur=['ad7761','8897b5','ea9b4c','f8e6d6','977063','9da2bd','c98950','dcc9b4'][i]
 cream='fff1da';color=colors[i]
 # Pear-shaped tummy in oversized dungarees.
 loft(fur,(0,0,0),[(.2,.3,.28),(.3,.53,.5),(.52,.69,.66),(.78,.72,.7),(1.02,.64,.62),(1.24,.5,.48),(1.4,.32,.3)],n=36)
 loft(cream,(0,0,.045),[(.8,.5,.62),(.95,.5,.625),(1.12,.42,.555),(1.27,.3,.45),(1.36,.12,.3)],n=36)
 loft(color,(0,0,0),[(.15,.3,.28),(.17,.42,.4),(.28,.585,.555),(.5,.735,.705),(.74,.765,.745),(.86,.752,.73),(.885,.735,.715)],n=36)
 ring('fff8e4',(0,.845,0),.742,.028)
 loft(color,(0,.98,.62),[(-.26,.4,.09),(-.23,.43,.115),(.1,.39,.1),(.16,.36,.08),(.18,.3,.03)],n=28)
 loft('fff8e4',(0,.93,.712),[(-.1,.17,.03),(-.08,.2,.045),(.07,.2,.045),(.09,.17,.03)],n=20)
 for k in [-1,1]:
  pipe(color,[(k*.31,1.1,.655),(k*.375,1.25,.52),(k*.4,1.35,.2),(k*.36,1.33,-.2),(k*.28,1.12,-.5),(k*.2,.86,-.66)],.07)
  cyl(G,k*.305,1.11,.715,.075,.05,Z,16)
  pipe('fff8e4',[(k*.44,.6,.6),(k*.56,.62,.5),(k*.66,.66,.36)],.018,6)
 # Six-link tail, each link is its own joint so it can whip around.
 for j in range(6):
  z=-.56-.21*j;r=.105-.014*j
  joint('Tail'+str(j),(0,.42,z))
  loft('ee9490',(0,.42,z),[(-.05,r*.5),(-.02,r*.9),(0,r),(.21,r-.014),(.235,(r-.014)*.8),(.25,.01)],(0,0,-1),12)
 joint('Skin',(0,1.36,0))
 loft(fur,(0,0,0),[(1.25,.3,.3),(1.31,.6,.56),(1.44,.83,.76),(1.65,.965,.885),(1.88,.985,.9),(2.12,.92,.83),(2.33,.78,.7),(2.5,.57,.53),(2.61,.34,.31),(2.65,.08,.08)],n=44)
 ball(cream,0,1.58,.66,.62,.33,.36,32)
 for j in [-1,0,1]:pipe(fur,[(j*.05,2.6,.1),(j*.11,2.76,.13),(j*.2,2.86,.22)],[.06,.045,.006],8)
 for k in [-1,1]:
  ball(cream,k*.2,1.7,.93,.31,.235,.23,24)
  ball('fc9697',k*.68,1.66,.62,.17,.1,.12)
  for j in range(3):
   ball('ae655a',k*(.24+.065*j),1.69+(j%2)*.06,1.145-j*.026,.02)
   pipe(T,[(k*.36,1.63+j*.05,1.05),(k*.78,1.6+j*.11,1.02),(k*(1.2-.05*j),1.52+j*.2,.86)],[.016,.012,.003],6)
 ball('ff6f86',0,1.85,1.15,.17,.118,.13,24);ball('ffd0d2',-.05,1.9,1.25,.04,.02,.026)
 pipe('542337',[(-.3,1.56,1.07),(-.17,1.5,1.11),(0,1.56,1.13),(.17,1.5,1.11),(.3,1.56,1.07)],.017,8)
 loft('7c2b3a',(0,1.45,1.02),[(-.13,.02,.02),(-.11,.12,.06),(-.02,.17,.08),(.05,.16,.07)],n=20)
 joint('ToothL',(-.08,1.52,1.08));box('fffdf5',-.082,1.4,1.1,.155,.26,.08,.035)
 joint('ToothR',(.08,1.52,1.08));box('fffdf5',.082,1.4,1.1,.155,.26,.08,.035)
 for k in [-1,1]:
  s='L' if k<0 else 'R'
  joint('Eye'+s,(k*.36,2.08,.7));ball('fffdf8',k*.36,2.08,.7,.275,.31,.24,28)
  joint('Pupil'+s,(k*.36,2.08,.7))
  ball(K,k*.345,2.07,.893,.128,.155,.07,24);ball('ffffff',k*.345-.04,2.13,.955,.045,.05,.02);ball('ffffff',k*.345+.045,2.02,.955,.022,.024,.015)
  joint('Brow'+s,(k*.37,2.46,.72))
  pipe(T,[(k*.2,2.45,.78),(k*.37,2.51,.74),(k*.54,2.45,.64)],[.026,.045,.018],10)
  joint('Ear'+s,(k*.7,2.4,0))
  # One continuous shell with a raised rim and a recessed pink center.
  profile=[(-.235,.01),(-.22,.19),(-.18,.34),(-.11,.47),(-.035,.535),(.055,.561),(.134,.55),(.198,.52),(.233,.48),(.241,.445),(.227,.411),(.198,.39),(.165,.354),(.13,.294),(.101,.221),(.084,.138),(.077,.058),(.076,.01)]
  loft(fur,(k*.98,2.56,0),[(z*.8,r*1.12,r*1.12) for z,r in profile],Z,48)
  group[4][9*48:12*48]=['da7381']*(3*48)
  group[4][12*48:-2]=['ffadac']*(5*48)
  group[4][-1]='ffadac'
  joint('Paw'+s,(k*.6,1.12,.12))
  pipe(fur,[(k*.6,1.12,.12),(k*.74,.96,.2),(k*.78,.78,.34)],[.15,.145,.13],16)
  ball(cream,k*.78,.72,.4,.19,.175,.19)
  for j in [-1,0,1]:ball('ffb3b0',k*.78+j*.09,.7,.55,.06,.065,.07,12)
  joint('Foot'+s,(k*.32,.26,.05))
  cyl(color,k*.32,.25,.05,.235,.24)
  ball('ffb3b0',k*.33,.105,.24,.23,.105,.4,24)
  for j in [-1,0,1]:ball('ffc7c2',k*.33+j*.125,.095,.56,.078,.085,.12,12)
 finish()
for i in range(8):pilot(i)
def drill(x,y,z,r,length):
 loft(S,(x,y,z),[(0,r),(.12*length,r),(.95*length,.06*r),(length,.001)],Z)
 for k in range(2):
  pts=[];rs=[]
  for j in range(85):
   t=j/85;ang=t*12+pi*k;rad=r*(1-.94*t)
   pts.append((x+rad*sin(ang),y+rad*cos(ang),z+length*t));rs.append(r*.118*(1-t*.87))
  pipe(M,pts,rs,8)
 ring(G,(x,y,z+.04),r,.12*r,Z)
def bolts(x,y,z,r,count=6,rad=.032,c=W):
 for j in range(count):
  a=tau*j/count
  cyl(c,x+r*sin(a),y+r*cos(a),z,rad,rad,Z,6)
for i in range(1,7):
 start('Tool'+str(i))
 paint=[R,G,R,B,A,G,'7c55e6'][i]
 cyl(D,0,.32,0,.087,1.76)
 cyl(paint,0,.68,0,.102,.69)
 for y in [-.52,-.45,.31,.98,1.12]:cyl(M,0,y,0,.136,.07)
 for j in range(8):cyl(S,0,-.37+j*.088,0,.102,.033)
 box(D,0,1.15,0,.28,.36,.33)
 if i==1:
  for k in [-1,1]:
   pipe(M,[(0,1.31,0),(0,1.29,k*.31),(0,1.2,k*.57),(0,1.04,k*.77),(0,.86,k*.93)],[.176,.168,.132,.086,.005],8)
   cyl(S,0,1.3,k*.23,.188,.09,Z,8)
  box(G,0,1.3,0,.452,.455,.376,.09)
  cyl(D,0,1.3,0,.114,.49,X,8);cyl(M,0,1.3,0,.065,.51,X,6)
 elif i==2:
  loft(R,(0,1.3,0),[(-.77,.25),(-.74,.39),(-.66,.47),(-.47,.47),(-.41,.4),(.41,.4),(.47,.47),(.66,.47),(.74,.39),(.77,.25)],Z)
  for k in [-1,1]:
   ring(W,(0,1.3,k*.46),.432,.027,Z);cyl(D,0,1.3,k*.76,.319,.055,Z)
   cyl(G,0,1.3,k*.794,.26,.04,Z)
  cyl(D,0,1.3,0,.421,.38,Z)
  for k in [-1,1]:cyl(G,k*.414,1.3,0,.121,.064,X,6)
 elif i==3:
  box(B,0,1.45,0,.285,1.31,.96,.127)
  box(M,0,1.45,0,.321,1.14,.79,.07)
  for k in [-1,1]:
   for a in range(5):
    for j in [-1,0,1]:
     ball(D,k*.164,1.05+a*.198,j*.221,.027,.077,.089,12)
     ball(W,k*.184,1.02+a*.198,j*.221,.037,.036,.091,12)
  pipe(D,[(0,2,.29),(0,2.24,.23),(0,2.24,-.23),(0,2,-.29)],.049)
 elif i==4:
  cyl(paint,0,1.23,0,.326,.94,Z);ball(D,0,1.23,-.43,.284)
  for z in [-.37,.23,.39]:cyl(S,0,1.23,z,.343,.066,Z)
  joint('RotorZ',(0,1.23,.46));drill(0,1.23,.46,.27,1.05)
 elif i==5:
  joint('RotorX',(0,1.42,0));cyl(M,0,1.42,0,.625,.098,X,48)
  for j in range(20):
   a=tau*j/20
   box(S,0,1.42+.632*cos(a),.632*sin(a),.122,.18,.142,.019,a+.47,X)
  for k in [-1,1]:
   ring(D,(k*.055,1.42,0),.48,.016,X)
   cyl(A,k*.06,1.42,0,.254,.19,X);cyl(D,k*.143,1.42,0,.121,.095,X,6)
 else:
  ball(L,0,1.56,0,.334)
  for j in range(5):
   a=tau*j/5
   pipe(G,[(r*sin(a),y,r*cos(a)) for r,y in [(.09,1.04),(.37,1.27),(.43,1.65),(.31,2.16)]],[.07,.084,.069,.004],8)
  ring(M,(0,1.39,0),.42,.037)
 finish()

def wheels(k,z,rad=.5,span=1.0):
 x=k*span
 joint('Tire'+('L' if k<0 else 'R')+('A' if z>0 else 'B'),(x,rad,z))
 cyl(K,x,rad,z,rad,.44,X,32)
 for j in range(16):
  a=tau*j/16
  box(D,x,rad+rad*cos(a),z+rad*sin(a),.445,.061,.123,.018,a,X)
 for j,(c,b,r) in enumerate([(S,.21,.76),(G,.244,.63),(D,.28,.47),(M,.306,.23)]):
  cyl(c,x+k*b,rad,z,r*rad,.063,X,16)
 for j in range(6):
  a=j*pi/3
  cyl(W,x+k*.318,rad+rad*.37*cos(a),z+rad*.37*sin(a),.029,.025,X,6)
def lamp(x,y,z,r):
 cyl(D,x,y,z,r,.19,Z);ring(M,(x,y,z+.1),r*.84,r*.1,Z)
 cyl(L,x,y,z+.12,r*.7,.05,Z)
def kart(i):
 start('Kart'+str(i))
 c=colors[i]
 box(D,0,.56,0,2.05,.44,2.64,.18)
 box(c,0,.87,0,2.11,.65,2.68,.27)
 box(S,0,.71,1.33,1.92,.17,.22)
 box(D,0,1.175,0,1.45,.15,1.46)
 box(T,0,1.245,-.12,1.21,.17,1.22)
 box(D,0,1.38,-.72,1.22,.55,.29,.12)
 box(c,0,1.275,1,1.65,.23,.74,.1)
 for k in [-1,1]:
  lamp(k*.69,1.15,1.33,.21)
  box(W,k*.226,1.393,1,.144,.012,.67,.003)
  box(W,k*1.042,.857,.02,.057,.167,1.66)
  box(D,k*1.051,.777,0,.093,.48,.54)
  for j in range(3):box(M,k*1.115,.639+.135*j,0,.052,.054,.4)
  for z in [-.8,.8]:box(c,k*1.077,1.069,z,.53,.14,.95,.07)
  box(R,k*.674,.89,-1.326,.405,.16,.086)
  for y,r,h,colr in [(1.26,.181,.69,S),(1.6,.142,.34,D),(1.8,.18,.11,M),(1.85,.115,.05,K)]:cyl(colr,k*.792,y,-.951,r,h)
  pipe(M,[(k*.741,1.22,.76),(k*.751,1.51,.59),(k*.741,1.54,.27)],.047)
  cyl(D,k*.741,1.54,.29,.078,.245,Z)
 box(D,0,.838,-1.348,.912,.456,.082)
 for j in range(5):box(S,(j-2)*.154,.837,-1.41,.082,.304,.062)
 cyl(S,0,.842,1.35,.482,.48,Z)
 joint('RotorZ',(0,.85,1.52))
 cyl(c,0,.85,1.56,.54,.24,Z);bolts(0,.85,1.699,.459,8)
 if i==0:drill(0,.85,1.68,.484,1.56)
 if i==1:
  for j in range(4):
   a=j*pi/2
   box(M,.43*sin(a),.85+.43*cos(a),1.85,.222,1.15,.22,.059,-a,Z)
   ball(R,.91*sin(a),.85+.91*cos(a),1.85,.173)
  cyl(G,0,.85,1.93,.245,.37,Z)
 if i==2:
  loft(B,(0,.85,1.69),[(0,.36),(.44,.41),(.84,.72),(.91,.747),(.91,.63),(.44,.33),(.04,.31)],Z)
  ring(M,(0,.85,2.57),.715,.061,Z)
  cyl(K,0,.85,2.22,.442,.07,Z);bolts(0,.85,2.61,.68,10,.041,L)
 if i==3:
  for j in range(3):
   a=j*tau/3
   drill(.352*sin(a),.85+.352*cos(a),1.69,.211,1.14)
 if i==4:
  ball(L,0,.85,1.96,.513)
  for j in range(8):
   a=j*pi/4
   box(G,.531*sin(a),.85+.531*cos(a),2,.15,.167,.88,.063,-a,Z)
  ring(M,(0,.85,2.21),.55,.045,Z)
 for k in [-1,1]:
  for z in [-.8,.8]:wheels(k,z)
 finish()
for i in range(5):kart(i)
for i in range(5):
 start('Bot'+str(i));c=[R,B,'9254ce',A,G][i]
 if i==2:
  loft(c,(0,0,0),[(-.43,.42),(-.31,.78),(-.14,1.2),(0,1.31),(.14,1.21),(.25,.68)])
  ring(M,(0,0,0),1.27,.064);ball('35bfd3',0,.23,0,.692,.528,.692)
  ring(D,(0,.265,0),.697,.047)
  for j in range(12):ball(L,1.12*sin(j*pi/6),.155,1.12*cos(j*pi/6),.074,n=12)
 else:
  box(D,0,-.23,0,1.61,.69,1.41,.21);box(c,0,.251,0,1.667,.822,1.501,.288)
  box(D,0,.339,.677,1.321,.456,.247,.111)
  for k in [-1,1]:
   ball(L,k*.32,.36,.814,.098,.144,.063)
   cyl(S,k*.816,.267,0,.23,.159,X)
   cyl(G,k*.902,.267,0,.151,.067,X,8)
   for j in range(3):box(S,k*.49,-.246+j*.14,-.718,.42,.061,.095)
  cyl(D,0,.678,0,.257,.16);ball(G,0,.74,0,.179)
  if i==0:
   for j in range(6):box(W,(j-2.5)*.212,-.105,.772,.189,.256,.203)
   joint('Jaw',(0,-.535,0))
   box(R,0,-.557,.635,1.53,.237,.716,.11)
   for j in range(6):box(W,(j-2.5)*.212,-.363,.896,.19,.243,.211)
  if i==1:
   joint('RotorX',(0,-.3,.871));cyl(M,0,-.3,.871,.34,1.63,X)
   for j in range(8):
    a=j*pi/4
    box(D,0,-.3+.34*sin(a),.871+.34*cos(a),1.32,.066,.077,.022,-a,X)
  if i==3:
   cyl(D,0,-.302,.97,.327,.868,Z)
   for z in [.81,.965,1.12,1.275]:ring(R,(0,-.302,z),.338,.047,Z)
   lamp(0,-.302,1.453,.271)
  if i==4:
   joint('RotorZ',(0,-.277,.721));drill(0,-.277,.721,.411,1.18)
  for k in [-1,1]:wheels(k,.003,.355,.76)
  for g in parts:
   if g[0].startswith('Tire'):g[1]=(g[1][0],-.392,g[1][2])
 finish()
for i in range(1,5):
 start('Hat'+str(i))
 if i==1:
  ball(G,0,.074,0,.64,.438,.625,32)
  cyl(A,0,.028,0,.66,.11);ball(G,0,.008,.252,.675,.075,.533)
  box(G,0,.34,0,.142,.394,.91)
  lamp(0,.224,.563,.195)
  for k in [-1,1]:
   for j in range(3):box(D,.49*k,.224,.185*(j-1),.093,.082,.084)
 if i==2:
  loft(W,(0,0,0),[(-.05,.48),(.1,.512),(.31,.43),(.52,.57)])
  ring(R,(0,.082,0),.503,.049)
  for j in range(8):ball('fffafa',.367*sin(j*pi/4),.535,.367*cos(j*pi/4),.311,.308+.046*sin(j),.306)
  ball(W,0,.64,0,.458,.304,.458)
 if i==3:
  loft(D,(0,0,0),[(0,.68),(.062,.711),(.112,.676),(.115,.47),(.23,.437),(.875,.562),(.929,.539)])
  cyl('ac2952',0,.235,0,.496,.191)
  box(G,0,.24,.498,.227,.221,.067);box(K,0,.24,.549,.123,.114,.048)
  ring(S,(0,.91,0),.516,.03)
 if i==4:
  cyl(G,0,.136,0,.555,.267);ring(A,(0,.09,0),.538,.042)
  for j in range(8):
   a=tau*j/8
   cyl(G,.466*sin(a),.367,.466*cos(a),.21,.38,Y,5,.02)
   ball(R if j%2 else L,.466*sin(a),.564,.466*cos(a),.069)
   ball(B if j%2 else R,.558*sin(a),.165,.558*cos(a),.073)
 finish()
start('Pack')
box('814125',0,0,0,1.04,.968,.566,.153)
box('bb6930',0,.151,-.205,1.057,.541,.296,.138)
for k in [-1,1]:
 box('582d21',k*.32,.018,-.284,.104,.84,.186,.035)
 box(G,k*.32,-.069,-.392,.176,.173,.035,.02)
box('f3cb85',0,-.228,-.288,.388,.251,.051,.056)
cyl('ae4528',0,-.228,-.326,.088,.05,Z,6)
finish()
start('Glove')
box(R,0,.06,.03,.892,.883,.89,.394);ball(R,-.372,-.039,.213,.232,.264,.217)
cyl(D,0,0,-.39,.394,.24,Z);ring(G,(0,0,-.469),.36,.051,Z)
box(W,0,.433,-.11,.344,.054,.21)
finish()
start('Hand')
ball('b98269',0,0,0,.205,.226,.261)
for j in [-1,0,1]:ball('eeb896',j*.119,.108,-.172,.093,.092,.14)
ball('d69579',-.153,.026,-.036,.123,.134,.172)
cyl(D,0,-.185,0,.245,.21);cyl(A,0,-.243,0,.254,.112);cyl(W,0,-.582,0,.241,.624)
finish()
for i,c in enumerate([B,'fb6083','4fcbea']):
 start('Core'+str(i))
 ball('753516',0,0,0,.994,.945,.211)
 ring(G,(0,0,.061),.941,.108,Z)
 ring(A,(0,0,.119),.783,.094,Z)
 for j in range(8):
  a=j*pi/4;ball(W,.838*sin(a),.838*cos(a),.187,.05,n=10)
 joint('Gem',(0,0,.55))
 loft(c,(0,0,.55),[(-.62,0),(-.088,.506),(.063,.5),(.34,.27)],Y,8,False)
 ring(L,(0,0,.55),.513,.021)
 finish()
start('Ore')
for j in range(6):
 a=j*2.4;x=1.05*sin(a);z=1.05*cos(a)
 ball('bc652e',x,.77,z,.761,.885,.76);cyl('ffcc71',x,1.32,z,.672,.29,Y,12,.527)
ball('d67932',0,1.91,0,.984,1.109,.984)
cyl('ffce76',0,2.54,0,.86,.446,Y,16,.666)
pipe('6e3b1a',[(0,2.6,0),(.25,3.22,.04)],.091)
ball('69ac39',.588,3.098,0,.614,.192,.34)
finish()
start('Gate')
ring(G,(0,0,0),1.58,.116,Z,80)
for j in range(18):
 a=j*tau/18;box(L if j%2 else W,1.58*sin(a),1.58*cos(a),0,.364,.302,.29,.069,-a,Z)
finish()
start('Rock')
random.seed(72)
loft(S,(0,0,0),[(-.36,.188),(-.11,.53),(.18,.42),(.32,.23)],Y,7,False)
for j,v in enumerate(group[2]):group[2][j]=v*random.uniform(.81,1.15)
finish()
oak='9c502d'; bread='e3994c'; walnut='542c25'; milk='ffdf9a'; red='c03726'; teal='317568'
def wheel(x,y,z,r,c):
 h=r*.83
 loft(c,(x,y,z),[(0,r*.86),(.08*h,.95*r),(.23*h,r),(.79*h,r),(.94*h,.96*r),(h,r*.84)],Y,32)
 for v in [.22,.76]:cyl('fa9d20' if c==G else 'a52921',x,y+v*h,z,r*1.005,h*.064)
 cyl(milk,x,y+.51*h,z+r,.216*r,.023*r,Z)
 cyl(oak,x,y+.51*h,z+r*1.019,.131*r,.026*r,Z,6)
def pot(x,y,z,r,c):
 loft(c,(x,y,z),[(0,r*.78),(.11*r,.94*r),(.25*r,r),(1.51*r,r),(1.66*r,.94*r),(1.83*r,.79*r),(2*r,.79*r)],Y,24)
 cyl(milk,x,y+.91*r,z,1.012*r,.72*r)
 cyl(c,x,y+.91*r,z+1.01*r,.28*r,.033*r,Z,8)
 cyl(walnut,x,y+.91*r,z+1.046*r,.175*r,.029*r,Z,8)
 cyl(red,x,y+2*r,z,.96*r,.28*r)
 cyl(W,x,y+2*r,z,.968*r,.094*r)
def crate(x,y,z,r):
 box(walnut,x,y+.45*r,z,2*r,.84*r,1.38*r)
 for k in [-1,1]:
  for j in range(3):
   box([oak,bread,oak][j],x,y+r*(.164+j*.315),z+.724*r*k,2.1*r,.301*r,.11*r,.029*r)
   box(oak,x+k*1.02*r,y+r*(.164+j*.315),z,.12*r,.30*r,1.46*r)
  for m in [-1,1]:
   box(bread,x+.901*r*k,y+.49*r,z+.799*r*m,.17*r,1.02*r,.13*r,.02*r)
   for a in [.19,.797]:cyl(walnut,x+.9*r*k,y+r*a,z+.87*r*m,.039*r,.03*r,Z,8)
 box(bread,x,y+.493*r,z+.814*r,1.9*r,.152*r,.123*r,.022*r,.42,Z)
start('Beacon')
# Brass lantern
cyl(walnut,0,.104,0,.314,.223);cyl(G,0,.594,0,.223,.876)
for j in range(4):cyl(oak,.169*sin(j*pi/2),.61,.169*cos(j*pi/2),.029,.87,Y,8)
cyl(teal,0,1.12,0,.366,.25,Y,12,.136);ring(walnut,(0,1.31,0),.132,.032,Z)
finish()
start('Panel')
crate(0,0,0,2.2);wheel(0,2.1,0,1.44,G)
finish()
start('Hub')
cyl(oak,0,-.12,0,10,.34,Y,48)
cyl(bread,0,.032,0,9.5,.087,Y,48)
cyl(teal,0,.085,0,6,.067,Y,48)
for j in range(14):box(oak if j%2 else 'b86634',(j-6.5)*.995,3.8,-5.7,.99,7.53,6.6,.062)
for k in [-1,1]:
 box(walnut,6.81*k,3.9,-2.36,.51,7.78,.52,.06)
 for y in [1.01,6.22]:box(bread,k*4.74,y,-2.298,4.32,.27,.39)
 box(walnut,k*4.51,3.44,-2.19,3.43,3.37,.35,.19)
 for a in [-1,1]:
  for b in [-1,1]:box('ffcc55',k*4.51+a*.708,3.44+b*.688,-1.98,1.21,1.19,.162,.09)
 box(teal,k*4.51,1.82,-1.91,3.76,.36,.95,.1)
 crate(k*8.46,0,-4,1.36);wheel(k*8.46,1.32,-4,1.1,G)
box(walnut,0,1.5,-2.12,4.66,3,.54)
cyl(walnut,0,3,-2.12,2.33,.54,Z,48)
box('291a1c',0,1.5,-1.83,3.91,3,.12)
cyl('291a1c',0,3,-1.83,1.956,.12,Z,48)
for j in range(16):
 x=(j-7.5)*.97;c=red if j%2 else W
 box(c,x,6.07,-1.71,.98,.199,2.51,.06,.24,X)
 cyl(c,x,5.75,-.51,.49,.15,Z)
box(walnut,0,7.39,-5.58,15.77,.5,8.48,.13)
for j in range(18):box(red if j%2 else 'da5132',(j-8.5)*.854,7.88,-5.73,.899,.54,8.83,.21)
box(walnut,0,7.56,-1.09,10.06,2.09,.47,.29)
box(teal,0,7.56,-.834,9.72,1.76,.13,.19)
for k in [-1,1]:ball(G,k*4.49,7.55,-.742,.135)
wheel(0,8.18,-4,2.52,G)
finish()
for i in range(1,6):
 start('Landmark'+str(i))
 crate(0,0,0,3.8)
 if i%2:pot(0,3.57,0,2.8,[0,teal,0,'713454',0,'ba4434'][i])
 else:
  for j in range(i):wheel(0,3.57+j*2.39,0,2.93,red if j%2 else G)
 finish()
start('Cheese')
random.seed(468)
pits=[]
for j in range(3000):
 a=random.random()*tau;r=random.uniform(.25,1.02)
 if j%3:
  p=V((10*sin(a),random.uniform(1,7),10*cos(a)));normal=V((sin(a),0,cos(a)))
  if r>min(p.y,8-p.y)-.24:continue
 else:
  p=V((random.uniform(-9,9),8,random.uniform(-9,9)));normal=Y
  if p.x**2+p.z**2>(9.55-r)**2:continue
 if all((q-p).length>r+rr+.21 for q,rr,_ in pits):pits.append((p,r,normal))
 if len(pits)>=147:break
n=384
profile=[(9.58,0),(9.82,.066),(9.943,.144),(10,.298)]+[(10,.36+i*.104) for i in range(71)]+[(9.98,7.77),(9.88,7.899),(9.71,7.987)]+[(9.61-i*.11,8) for i in range(88)]
for j,(rad,y) in enumerate(profile):
 row=[(p,r,normal) for p,r,normal in pits if abs(y-p.y)<r and abs(rad-hypot(p.x,p.z))<r]
 for i in range(n):
  t=i*tau/n;v=V((rad*sin(t),y,rad*cos(t)));depth=0
  for p,r,normal in row:
   s=(v-p).length/r
   if s<1:
    depth=(1-s*s)**1.62
    v-=normal*(depth*r*.776);break
  group[2].append(xyz(v))
  if j:
   k=j*n+i;l=j*n+(i+1)%n
   group[3].append((k-n,l-n,l,k))
   group[4].append('d86d0d' if depth>.3 else ('f3970f' if depth>.07 or y<.31 else 'ffbf27'))
   group[5].append(True)
group[3].extend([tuple(reversed(range(n))),tuple(range(len(group[2])-n,len(group[2])))])
group[4].extend(['ffbf27']*2);group[5].extend([False]*2)
finish()
for i in range(3):
 start('Shelf'+str(i))
 box(walnut,0,66,-16,94,134,2)
 for k in [-1,1]:
  box(oak,k*45,66,12,4,135,5,.34)
  box(bread,k*45,66,14.61,1.14,135,.38)
 for j in range(5):
  h=33*j
  box(oak,0,h,0,94,3.6,32,.39)
  box(bread,0,h,16,94,.85,.58)
  if j==4:continue
  for k in range(3):
   x=28*(k-1);y=h+1.8
   v=(i*8+j*4+k)%7
   if v in [1,4,5]:
    pot(x,y,0,11,[teal,'792c43','c35532','5b8347'][(i+j+k)%4])
   elif v in [2,3]:
    for m in range(2 if v==2 else 1):crate(x,y+m*12.3,0,12.5)
   else:
    for m in range(2+(k%2)):wheel(x,y+m*9.39,0,11.31,red if m==1 else G)
 finish()
start('Lamp')
cyl(walnut,0,44,0,.44,88)
loft(teal,(0,0,0),[(0,13),(.67,13.23),(5,7),(8,4),(10,4)],Y,32)
cyl(bread,0,.19,0,13.32,.91)
ball('fff4ae',0,-.65,0,5,4,5)
finish()
start('Barrel')
loft(oak,(0,0,0),[(0,9),(3,10),(12,11),(18,11),(27,10),(30,9)])
for h,r in [(2,9.9),(8,10.9),(22,10.9),(28,9.9)]:cyl('4b3732',0,h,0,r,1.51)
cyl(bread,0,30,0,8,.52)
wheel(0,30.3,0,7,G)
finish()
# --- Friend chaos: the cat, treasure hidden in the cheese and the trading post ---
cat1='f08a34';cat2='c2571d';catw='fff0dc'
start('Cat')
# Bust of a colossal tabby, origin below the chin. Eyes, pupils, jaw and ears move in Cat.gd.
loft(cat1,(0,0,0),[(-26,13,10),(-14,11.5,9),(-6,8.5,7.5),(0,8,7)],n=48)
loft(catw,(0,0,2.5),[(-26,8,9),(-14,7.4,8.4),(-6,5.8,7),(-1,4,5.4)],n=36)
ring('c52f3a',(0,-3.2,.4),8.7,.95);ball(G,0,-5.4,9.3,1.7);box(walnut,0,-6.1,10.75,1.7,.3,.5,.1);ball('542c25',0,-5.7,10.9,.35)
joint('Skin',(0,0,0))
loft(cat1,(0,7,0),[(-8,3,3),(-7.2,6,5.5),(-5,9.6,8),(-2,11.6,9.4),(1,11.7,9.6),(4,10.3,8.7),(6.6,7.6,6.6),(8.2,4,3.6),(8.6,.4,.4)],n=56)
for k in [-1,1]:
 ball(catw,k*2.9,3.6,8.4,3.7,2.7,2.7,32);ball(cat1,k*7.6,3.8,4.6,4.4,3.6,4,28)
 for j in range(3):
  pipe(catw,[(k*4.5,3.9-j*.7,10),(k*10,4.6-j*1.4,9.6),(k*16,4.5-j*2.4,7)],[.14,.1,.02],6)
  ball(cat2,k*(3.3+j*.7),4+(j%2)*.7,10.85-j*.35,.17)
  pipe(cat2,[(k*9.6,8.3-j*2.2,5.6),(k*11,8-j*2.2,2.6),(k*11.9,7.7-j*2.2,-1.5)],[.12,.62,.1],10)
ball(cat2,0,5.1,10.9,1.25,.85,.8,24)
for j,(x,h) in enumerate([(-2.6,12.6),(0,13.3),(2.6,12.6)]):pipe(cat2,[(x*.8,10.7,8.1),(x,h,6.6),(x*1.25,h+1.9,3.6)],[.1,.78,.15],10)
joint('Jaw',(0,2.8,5.6));loft('7b2434',(0,1.9,7.6),[(-1.1,1.5,1.3),(-.2,2.6,2.6),(.6,2.7,2.7)],n=28);loft(catw,(0,.9,7.5),[(-1.2,.6,.6),(-.7,2.1,2),(.2,3,3),(.7,2.9,2.8)],n=28);ball('ff8790',0,2.1,8.6,1.4,.5,1.7)
joint('Fangs',(0,3,9))
for k in [-1,1]:cyl('fffdf0',k*1.5,1.7,9.7,.05,1.9,Y,12,.42)
for k in [-1,1]:
 s='L' if k<0 else 'R'
 joint('Eye'+s,(k*4.4,8,6.9));ball('2b1a20',k*4.4,8,6.75,2.75,2.55,2,32);ball('f6e04b',k*4.4,8,7.25,2.4,2.25,1.8,32);ball('a4cf3a',k*4.4,8,7.75,1.8,1.75,1.5,32)
 joint('Pupil'+s,(k*4.4,8,6.9));ball(K,k*4.4,8,8.95,.55,1.55,.5,24);ball('ffffff',k*4.4-.5,8.8,9.4,.36)
 joint('Ear'+s,(k*6.4,12,0))
 loft(cat1,(k*7,11,0),[(0,4,2.2),(3,3,1.7),(6,1.2,.8),(7.1,.12,.12)],(k*.28,1,0),24)
 loft('f3a0a0',(k*7.05,11.5,1.25),[(0,2.5,1.2),(2.6,1.9,.95),(5,.6,.3),(5.4,.05,.05)],(k*.28,1,0),20)
finish()
start('Paw')
loft(cat1,(0,0,0),[(.3,2.6,2.8),(1.2,3.5,3.7),(3,3.7,3.8),(5,3,3),(8,2.5,2.5),(48,3.4,3.4)],n=36)
loft(catw,(0,0,.05),[(.1,2.5,2.7),(1,3.62,3.82),(3,3.82,3.92),(4.6,3.3,3.3),(4.9,2.9,2.9)],n=36)
for j in range(4):
 x=(j-1.5)*1.75
 ball(catw,x,1.25,3.1-abs(j-1.5)*.35,1.15,1.25,1.6,24);ball('ff9aa0',x,.42,3.5-abs(j-1.5)*.35,.62,.4,.75,16)
 cyl('fffdf0',x,.75,4.9-abs(j-1.5)*.35,.05,1,(0,-.5,1),10,.2)
ball('ff9aa0',0,.4,.2,1.7,.4,1.4,24)
for j in range(5):ring(cat2,(0,8+j*7,0),2.6+j*.17,.42)
finish()
start('Hopper')
# Crumb scale with a brass funnel. Origin in front of the machine, mice empty their packs into the top.
box(oak,0,.3,0,6.4,.6,5,.12);box(walnut,0,1.5,-.3,5,2.2,3.4,.2);box(teal,0,1.5,1.45,4.4,1.7,.18,.1)
loft(G,(0,2.5,-.3),[(0,1),(.5,1.1),(1.7,2.5),(2.4,3),(2.55,3.05),(2.55,2.82),(1.7,2.3),(.5,.85),(.4,.02)],n=40)
ring(A,(0,5.02,-.3),2.95,.17);ring(walnut,(0,3.05,-.3),1.16,.14)
cyl(W,0,1.55,1.56,.7,.12,Z,32);ring(G,(0,1.55,1.62),.7,.07,Z)
for j in range(9):
 a=-2.2+j*.55;box(K,.55*sin(a),1.55+.55*cos(a),1.64,.05,.14,.02,.005,-a,Z)
for k in [-1,1]:
 cyl(M,k*2.85,2.2,-.3,.13,3.2);ball(R if k<0 else L,k*2.85,3.95,-.3,.27)
 for y in [.9,2.1]:cyl(G,k*1.9,y,1.56,.11,.1,Z,6)
joint('Dial',(0,1.55,1.68));box(R,0,1.8,1.7,.08,.6,.03,.01);cyl(walnut,0,1.55,1.71,.1,.05,Z)
finish()
start('Cushion')
# A tomato pincushion holds every golden needle the crew has won.
for j in range(8):
 a=j*pi/4;ball('d8322d',1.15*sin(a),1.45,1.15*cos(a),1.5,1.4,1.5,24)
ball('c92823',0,1.5,0,2,1.52,2,28)
for j in range(6):
 a=j*pi/3;pipe('4d9440',[(0,2.98,0),(.8*sin(a),3.1,.8*cos(a)),(1.7*sin(a),2.75,1.7*cos(a))],[.3,.26,.03],10)
cyl('4d9440',0,3.3,0,.13,.6);cyl(oak,0,.12,0,3,.24,Y,40)
finish()
gold='ffc42e'
start('Needle')
loft(gold,(0,0,0),[(-3.3,.01),(-2.7,.09),(-1,.17),(1.8,.2)],Y,16)
pipe(gold,[(0,1.7,0),(-.24,2.1,0),(-.27,2.7,0),(-.13,3.15,0),(0,3.25,0),(.13,3.15,0),(.27,2.7,0),(.24,2.1,0),(0,1.7,0)],.13,12)
pipe('e8395a',[(0,2.4,-.1),(.2,2.5,.25),(.65,2.2,.3),(.8,1.5,.15),(.6,.9,.2),(.85,.3,.1),(.7,-.1,.2)],[.06]*7,8)
finish()
start('Duck')
ball('ffd62e',0,0,-.05,.62,.5,.72,28);ball('ffd62e',0,.72,.28,.42,.42,.42,28);pipe('ffd62e',[(0,.1,-.55),(0,.3,-.78),(0,.5,-.9)],[.24,.16,.03],12)
loft(A,(0,.66,.62),[(0,.22,.1),(.2,.2,.08),(.3,.1,.03)],Z,16)
for k in [-1,1]:ball(K,k*.18,.84,.62,.07,.09,.05,12);ball('ffc112',k*.58,.05,-.05,.13,.28,.42,16)
finish()
start('Sock')
pipe('e84b50',[(0,.95,-.2),(0,.4,-.2),(0,-.1,-.18),(0,-.42,.05),(0,-.5,.45),(0,-.48,.75)],[.33,.32,.34,.36,.34,.2],18)
for y in [.15,.45]:ring('fff4e0',(0,y,-.2),.33,.05)
cyl('fff4e0',0,.95,-.2,.37,.3);ball('fff4e0',0,-.49,.68,.3,.29,.28)
box('7fb7e8',.31,-.25,-.1,.1,.3,.3,.04)
finish()
start('Button')
cyl('3b8fe0',0,0,0,.8,.2,Z,40);ring('6fb6f5',(0,0,.1),.68,.1,Z)
for x in [-1,1]:
 for y in [-1,1]:cyl('17345e',x*.18,y*.18,.02,.1,.22,Z,12)
finish()
start('Coin')
cyl(gold,0,0,0,.75,.16,Z,48);ring('ffe07a',(0,0,.08),.66,.06,Z);ring('ffe07a',(0,0,-.08),.66,.06,Z)
for z in [-1,1]:
 box('e08d12',0,.12,z*.09,.5,.12,.05,.02,.35,Z);box('e08d12',-.06,-.1,z*.09,.5,.34,.05,.04,.35,Z)
finish()
start('Marble')
ball('59d3ee',0,0,0,.62,n=36);ring('ff5f93',(0,0,0),.6,.05,(1,.5,.3));ring('ffe15c',(0,0,0),.6,.05,(-.4,1,.4))
finish()
start('Thimble')
loft(M,(0,-.55,0),[(0,.6),(.05,.66),(.13,.66),(.18,.58),(.8,.47),(1.02,.38),(1.1,.2),(1.12,.01)],Y,32)
for j in range(4):
 for k in range(12):
  a=(k+j%2*.5)*pi/6;ball(S,(.565-.04*j)*sin(a),-.22+j*.17,(.565-.04*j)*cos(a),.035,n=8)
finish()
start('Spoon')
pipe(M,[(0,-1.3,.05),(0,-.6,.0),(0,.2,.04),(0,.55,0)],[.12,.08,.07,.14],12);loft(M,(0,1.05,-.06),[(-.6,.1,.03),(-.4,.32,.08),(0,.43,.11),(.35,.33,.09),(.55,.02,.02)],Y,24);ball(S,0,1.05,.03,.31,.42,.04,20)
finish()
start('Tooth')
loft(gold,(0,0,0),[(-.1,.42,.36),(.2,.52,.44),(.45,.5,.42),(.55,.38,.3),(.5,.1,.1)],Y,24)
for k in [-1,1]:pipe(gold,[(k*.2,0,0),(k*.26,-.4,0),(k*.2,-.75,0)],[.24,.17,.03],12)
ball('fff4b8',-.2,.3,.38,.09,.14,.05,12)
finish()
start('Dice')
box('fff6e8',0,0,0,1,1,1,.16)
for p in [(0,0,.5),(.5,.22,.22),(.5,-.22,-.22),(-.5,0,0),(-.5,.25,.25),(-.5,-.25,-.25),(.22,.5,.22),(-.22,.5,-.22),(.22,.5,-.22),(-.22,.5,.22),(.2,.2,-.5),(-.2,-.2,-.5)]:ball(R,*p,.095,n=12)
finish()
start('Gem')
loft('56e8ff',(0,0,0),[(-.5,.01),(-.05,.42),(.1,.42),(.33,.24)],Y,7,False);loft('c9fbff',(0,.05,0),[(-.3,.02),(0,.43),(.03,.43)],Y,7,False)
finish()
start('Bomb')
# Chili-stuffed cherry tomato with a lit fuse.
ball('e02a22',0,0,0,.62,.58,.62,28)
for j in range(5):
 a=j*tau/5;pipe('4d9440',[(0,.56,0),(.25*sin(a),.6,.25*cos(a)),(.48*sin(a),.45,.48*cos(a))],[.11,.09,.01],8)
pipe('c9a368',[(0,.55,0),(.05,.85,0),(.22,1.02,.05)],.045,8)
pipe('ff9b18',[(-.35,-.1,.5),(-.1,.12,.66),(.12,-.05,.65),(.38,.14,.5)],.05,8)
joint('Spark',(.22,1.05,.05));ball('ffe14a',.22,1.06,.05,.1);ball('fffbe0',.22,1.06,.05,.06)
finish()
start('Heap')
random.seed(9)
for j in range(16):
 a=j*2.4;r=.13*j**.55;ball(['ffc437','ffb12b','ffd85e'][j%3],r*sin(a),.17*(1-r/.7),r*cos(a),random.uniform(.12,.2),random.uniform(.1,.16),n=8)
finish()
for i in range(5,13):
 start('Hat'+str(i))
 if i==5:
  ball(R,0,.03,0,.6,.42,.6,28)
  for j in range(6):
   a=j*pi/3;pipe('ffd84a' if j%2 else '41b0f0',[(0,.45,0),(.36*sin(a),.36,.36*cos(a)),(.59*sin(a),.06,.59*cos(a))],.045,8)
  loft('41b0f0',(0,.02,.5),[(0,.5,.32),(.06,.5,.34),(.09,.46,.3)],Y,24)
  cyl(M,0,.56,0,.04,.3)
  joint('RotorY',(0,.72,0));ball(G,0,.72,0,.09)
  for k in [-1,1]:box('ffd84a' if k<0 else R,k*.4,.72,0,.7,.035,.2,.015,k*.3,X)
 if i==6:
  ball(S,0,.02,0,.66,.5,.64,30);ring(G,(0,.06,0),.65,.07);box(G,0,.3,.0,.13,.42,1.2,.05)
  for k in [-1,1]:
   cyl(G,k*.6,.24,0,.17,.12,X);pipe('fff3d6',[(k*.62,.24,0),(k*.95,.3,0),(k*1.12,.6,0),(k*1.08,.95,0)],[.15,.13,.09,.01],14)
 if i==7:
  cyl('ff62a5',0,.62,0,.5,1.25,Y,32,.03)
  for j in range(14):
   a=j*2.4;h=.1+j*.075;r=.5*(1-h/1.27);ball(['ffe14a','5fe0ff','ffffff'][j%3],r*sin(a),h,r*cos(a),.065,n=10)
  for j in range(8):ball('ffe14a',.09*sin(j*pi/4),1.28,.09*cos(j*pi/4),.09,n=10)
  ring('ffffff',(0,.02,0),.5,.06)
 if i==8:
  box('ff7417',0,0,0,1.3,.1,1.3,.05)
  loft('ff7417',(0,.04,0),[(0,.52),(1.3,.12),(1.33,.02)],Y,28)
  loft('fff8ee',(0,.04,0),[(.35,.425),(.36,.43),(.62,.345),(.63,.34)],Y,28);loft('fff8ee',(0,.04,0),[(.85,.275),(.86,.28),(1.05,.215),(1.06,.21)],Y,28)
 if i==9:
  for j in range(9):
   a=j*tau/9;r=.55+.14*sin(j*2.7);ball('fffaf0',r*sin(a),.04-.05*(j%2),r*cos(a),.3,.075,.3,18)
  ball('fffaf0',0,.07,0,.6,.1,.6,28);ball('ffb515',.05,.16,.05,.27,.2,.27,24);ball('ffe9a8',-.04,.3,.14,.07,.04,.07,10)
 if i==10:
  loft('4a3aa8',(0,0,0),[(0,.98),(.05,1),(.09,.9),(.12,.53),(.6,.38),(1.05,.2,.2,-.08),(1.5,.02,.02,-.34)],Y,32)
  ring(G,(0,.16,0),.52,.06)
  for j in range(9):
   a=j*2.4;h=.32+j*.09;r=.5-h*.3;ball('ffe14a',r*sin(a),h,r*cos(a),.055,n=8)
 if i==11:
  loft('ffbf27',(0,0,0),[(-.05,.6),(.0,.72),(.38,.72),(.45,.66)],Y,3);group[5][-2:]=[False]*2
  for x,y,z,r in [(.1,.2,.33,.12),(-.18,.3,.3,.08),(.3,.43,.0,.13),(-.15,.45,-.1,.1)]:ball('e0890f',x,y,z,r,r,.1 if y<.4 else r)
 if i==12:
  ball('ffd62e',0,.22,-.05,.46,.36,.54,24);ball('ffd62e',0,.72,.22,.31,.31,.31,24);pipe('ffd62e',[(0,.3,-.45),(0,.5,-.68)],[.17,.02],10)
  loft(A,(0,.67,.47),[(0,.17,.08),(.18,.14,.05),(.24,.05,.02)],Z,14)
  for k in [-1,1]:ball(K,k*.13,.8,.47,.05,.07,.04,10);ball('ffc112',k*.43,.24,-.05,.1,.21,.32,14)
 finish()
start('Trap')
# Mousetrap turned catapult. The Arm swings up from the far end.
box('c98a4b',0,.25,0,5,.5,8.6,.12);box('e6b070',0,.51,0,4.4,.04,8,.01)
for z in [-3.2,3.2]:box(R,0,.54,z,4.4,.03,.3,.01)
for k in [-1,1]:
 pipe(M,[(k*(1.1+.09*j)+.0,.85+.32*sin(j*1.57),-.1+.32*cos(j*1.57)) for j in range(13)],.075,8)
 cyl(S,k*2.2,.72,-.1,.2,.5)
cyl(M,0,.85,-.1,.12,4.6,X)
joint('Arm',(0,.85,-.1))
pipe(S,[(-1.9,.85,-.1),(-1.9,.72,3.2),(-1.5,.68,3.6),(1.5,.68,3.6),(1.9,.72,3.2),(1.9,.85,-.1)],.13,10)
cyl('ffd84a',0,.72,2.3,1.45,.18,Y,32);ring(R,(0,.8,2.3),1.2,.07);ring(R,(0,.8,2.3),.55,.07)
for k in [-1,1]:box(S,k*1.6,.74,2.3,.6,.12,.3,.03)
finish()
save()
