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
   for ob in obs:ob.location+=V(((i-48)*110,168,0))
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
 start('Mouse'+str(i))
 fur=['ad7761','8897b5','ea9b4c','f8e6d6','977063','9da2bd','c98950','dcc9b4'][i]
 color=colors[i]
 loft(W,(0,0,0),[(.24,.34),(.31,.53,.44),(.5,.63,.54),(.87,.64,.54),(1.2,.53,.46),(1.36,.34)])
 cyl(D,0,.52,0,.63,.15);box(S,0,.52,.62,.27,.15,.08)
 box(color,0,.52,.673,.15,.08,.04)
 box(color,0,.88,.486,.72,.47,.206,.109)
 for k in [-1,1]:
  pipe(color,[(k*.305,.86,.572),(k*.42,1.22,.44),(k*.425,1.28,-.35)],.074)
  ball(G,k*.274,1.022,.588,.059)
 ring(D,(0,1.26,0),.55,.14)
 ring(color,(0,1.26,.04),.61,.12)
 ball(color,-.49,1.16,.52,.19,.16,.18)
 pipe(color,[(-.48,1.2,.54),(-.67,1,.6),(-.71,.8,.56)],.103)
 # swept tapered tail
 pts=[(.18+.052*j,.42-.02*j,-.4-.089*j) for j in range(10)]
 pts += [(.65+.4*sin(j*.19),.24+.075*(1-cos(j*.19)),-1.2-.34*(1-cos(j*.19))) for j in range(1,21)]
 pipe('e88d8b',pts,[.082-j*.002 for j in range(len(pts))],12)
 joint('Skin')
 loft(fur,(0,0,0),[(1.28,.31,.3),(1.33,.56,.52),(1.46,.78,.7),(1.67,.9,.82),(1.89,.925,.84),(2.12,.87,.77),(2.33,.75,.66),(2.5,.56,.52),(2.61,.34,.31),(2.65,.08,.08)],n=40)
 ball('fff1da',0,1.59,.66,.55,.31,.28,32)
 for k in [-1,1]:
  ball('fff1da',k*.185,1.695,.86,.285,.215,.21,24)
  ball('fc9697',k*.59,1.73,.637,.145,.084,.093)
  for j in range(3):
   ball('ae655a',k*(.22+.061*j),1.69+(j%2)*.056,1.064-j*.022,.018)
   pipe(T,[(k*.32,1.63+j*.05,.985),(k*.71,1.6+j*.11,.96),(k*(1.09-.05*j),1.54+j*.18,.81)],[.014,.011,.003],6)
 ball('542337',0,1.82,1.051,.15,.103,.119,24);ball('ffbea3',-.045,1.864,1.146,.035,.017,.024)
 for k in [-1,1]:
  pipe(T,[(0,1.594,1.003),(k*.095,1.54,1.025),(k*.201,1.557,1.018),(k*.26,1.586,1.007)],.015)
  pipe(T,[(k*.29,2.246,.731),(k*.40,2.28,.676),(k*.51,2.255,.61)],[.018,.032,.01])
  joint('Tooth'+str(k),(k*.079,1.45,.971));box('fffdf5',k*.079,1.45,.971,.145,.193,.094,.035)
  joint('Eye'+str(k),(k*.406,1.997,.757))
  ball('361d28',k*.406,1.997,.757,.148,.194,.114,24)
  ball(K,k*.406,2.026,.779,.131,.15,.109)
  ball('ffffff',k*.406-.039,2.089,.868,.046);ball('ffe2ce',k*.406+.057,1.966,.862,.019)
  joint('Ear'+str(k),(k*.785,2.395,0))
  # One continuous shell with a raised rim and a recessed pink center.
  profile=[(-.235,.01),(-.22,.19),(-.18,.34),(-.11,.47),(-.035,.535),(.055,.561),(.134,.55),(.198,.52),(.233,.48),(.241,.445),(.227,.411),(.198,.39),(.165,.354),(.13,.294),(.101,.221),(.084,.138),(.077,.058),(.076,.01)]
  loft(fur,(k*.855,2.411,0),[(z,r,r*1.05) for z,r in profile],Z,48)
  group[4][9*48:12*48]=['da7381']*(3*48)
  group[4][12*48:-2]=['ffadac']*(5*48)
  group[4][-1]='ffadac'
  joint('Paw'+str(k),(k*.676,.82,.29))
  ball(W,k*.668,.975,.14,.238,.32,.224)
  cyl(color,k*.68,.815,.264,.216,.135)
  ball(D,k*.68,.67,.318,.218,.204,.234)
  ball(M,k*.68,.646,.396,.193,.17,.182)
  ball(W,k*.54,.715,.454,.102)
  joint('Foot'+str(k),(k*.365,.19,.24))
  box(D,k*.365,.124,.23,.514,.2,.77,.1)
  box(W,k*.365,.262,.218,.49,.307,.727,.14)
  box(color,k*.365,.31,.418,.482,.101,.142)
  cyl(S,k*.365,.389,.132,.231,.103)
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
save()
