extends Node3D
# The diggable cheese. A byte density field (128 = surface, more = solid) is carved by bites
# and turned into smooth chunk meshes (surface nets) on worker threads.
const CHUNK=12
const SCALE=48.0

# shape, radius, height, bubbles, name, wax, curd, deep curd, crumb value
const LOAVES=[
	["round",13.0,9.0,14,"Roter Racker","e0332b","ffe48a","f7b733",1.0],
	["wedge",26.0,14.0,40,"Emmentaler-Ecke","f0a020","ffd84a","f09a1c",1.7],
	["ball",18.0,30.0,18,"Edamer Kugel","f2b01e","ffc84e","ea8a22",2.8],
	["block",22.0,13.0,26,"Feta-Festung","f4f1e6","fffdf2","d9e4d8",4.6],
	["tower",25.0,21.0,34,"Blauschimmel-Turm","b9c7c9","f1efdf","6f93b8",7.5],
	["round",36.0,19.0,60,"Gouda-Gigant","ee7d1a","ffc02e","e07d10",12.0],
]

var shape="round"
var R=13.0
var H=9.0
var nx=0
var ny=0
var nz=0
var origin=Vector3.ZERO
var field=PackedByteArray()
var total=1.0
var left=1.0
var bubbles=[]
var chunks={}
var dirty={}
var running={}
var results=[]
var lock=Mutex.new()
var stamp=0
var pending=0
var material=ShaderMaterial.new()

func _init():
	material.shader=preload("res://Cheese.gdshader")

static func spec(i):
	var s=LOAVES[mini(i,LOAVES.size()-1)].duplicate()
	if i>=LOAVES.size():
		# After the last named loaf the shapes repeat with ever richer cheese.
		s=LOAVES[1+(i-1)%(LOAVES.size()-1)].duplicate()
		s[4]="Reifer "+s[4]+" "+"★".repeat(mini(5,1+(i-LOAVES.size())/5))
		s[8]=12.0*pow(1.45,i-LOAVES.size()+1)
	return s

static func outline(kind,r,h,p):
	# Signed distance to the untouched loaf, negative inside. The loaf stands on y=0.
	var round_edge=1.6
	var a
	match kind:
		"ball":
			return (Vector3(p.x,(p.y-h*.46)*r/(h*.54),p.z).length()-r)*.9
		"wedge":
			# Slice of a wheel: two straight cuts and a rounded back.
			var q=Vector2(absf(p.x),p.z+r*.62)
			a=maxf(q.length()-r*1.35,q.x*.8829-q.y*.4695)
		"block":
			var b=Vector2(absf(p.x)-r,absf(p.z)-r*.62)
			a=maxf(b.x,b.y)
			if a>-round_edge:a=Vector2(maxf(b.x+round_edge,0),maxf(b.y+round_edge,0)).length()-round_edge
		"tower":
			var best=1e9
			for j in 3:
				var rr=r*(1.0-j*.27)
				best=minf(best,rounded(Vector2(p.x-sin(j*2.1)*j*1.1,p.z-cos(j*2.1)*j*1.1).length()-rr,p.y-h*(j+1)/3.0,1.2))
			return best
		_:
			a=Vector2(p.x,p.z).length()-r
	return rounded(a,p.y-h,round_edge)

static func rounded(a,b,e):
	var x=a+e
	var y=b+e
	return minf(maxf(x,y),0.0)+Vector2(maxf(x,0),maxf(y,0)).length()-e

func build(index,rng_seed):
	var s=spec(index)
	shape=s[0]
	R=s[1]
	H=s[2]
	clear_chunks()
	var half=ceil((R*1.42 if shape=="wedge" else R)+3)
	nx=int(half*2+1)
	nz=nx
	ny=int(ceil(H)+6)
	origin=Vector3(-half,-2,-half)
	field=PackedByteArray()
	field.resize(nx*ny*nz)
	total=0.0
	for z in nz:
		for x in nx:
			var px=origin.x+x
			var pz=origin.z+z
			if absf(px)>R*1.45+2 or absf(pz)>R*1.45+2:continue
			var o=(z*ny)*nx+x
			for y in range(1,ny):
				var d=outline(shape,R,H,Vector3(px,maxf(origin.y+y,1.0),pz))
				if d>2.6:continue
				var v=clampi(int(128.0-d*SCALE),0,255)
				field[o+y*nx]=v
				if y>=2:total+=clampf((v-104)/48.0,0,1)
	left=total
	# Natural holes: some open to the air, some are hidden caverns.
	var rng=RandomNumberGenerator.new()
	rng.seed=rng_seed
	bubbles.clear()
	for tries in 4000:
		if bubbles.size()>=s[3]:break
		var p=random_inside(rng,-1.0)
		var r=rng.randf_range(1.2,2.0+R*.055)
		if tries%4==0:r*=1.25
		if p.y<r*.6+1.2:continue
		var free=true
		for b in bubbles:
			if b[0].distance_to(p)<b[1]+r+1.0:
				free=false
				break
		if free:
			bubbles.append([p,r])
			carve(p,r,0.0)
	total=left
	material.set_shader_parameter("wax",Color(s[5]))
	material.set_shader_parameter("curd",Color(s[6]))
	material.set_shader_parameter("deep",Color(s[7]))
	material.set_shader_parameter("marble",1.0 if shape=="tower" else 0.0)
	mark_all()

func random_inside(rng,margin):
	for i in 200:
		var p=Vector3(rng.randf_range(-R*1.4,R*1.4),rng.randf_range(1,H),rng.randf_range(-R*1.4,R*1.4))
		if outline(shape,R,H,p)<margin:return p
	return Vector3(0,H*.5,0)

func clear_chunks():
	stamp+=1
	for c in chunks.values():c[0].queue_free()
	chunks.clear()
	dirty.clear()
	running.clear()

func mark_all():
	for z in range(0,ceili(nz/float(CHUNK))):
		for y in range(0,ceili(ny/float(CHUNK))):
			for x in range(0,ceili(nx/float(CHUNK))):
				dirty[Vector3i(x,y,z)]=true

func at(p):
	var q=Vector3i((p-origin).round())
	if q.x<0 or q.y<0 or q.z<0 or q.x>=nx or q.y>=ny or q.z>=nz:return 0
	return field[(q.z*ny+q.y)*nx+q.x]

func solid(p):
	# Trilinear sample for exact bite and cover checks.
	var q=p-origin
	var i=Vector3i(q.floor())
	if i.x<0 or i.y<0 or i.z<0 or i.x>=nx-1 or i.y>=ny-1 or i.z>=nz-1:return false
	var f=q-Vector3(i)
	var o=(i.z*ny+i.y)*nx+i.x
	var up=nx
	var back=nx*ny
	var a=lerpf(lerpf(field[o],field[o+1],f.x),lerpf(field[o+up],field[o+up+1],f.x),f.y)
	var b=lerpf(lerpf(field[o+back],field[o+back+1],f.x),lerpf(field[o+back+up],field[o+back+up+1],f.x),f.y)
	return lerpf(a,b,f.z)>128.0

func ray(from,dir,reach):
	var t=0.0
	while t<=reach:
		var p=from+dir*t
		if p.y<0:return null
		if solid(p):return p
		t+=.22
	return null

func covered(p):
	# A roof of cheese hides a mouse from the cat.
	return ray(p+Vector3.UP*1.4,Vector3.UP,H+3)!=null

func carve(p,r,rough=.16):
	# Deterministic on every peer: only ever lowers the density, so order does not matter.
	var q=p-origin
	var lo=Vector3i((q-Vector3.ONE*(r+1.6)).floor()).max(Vector3i.ZERO)
	var hi=Vector3i((q+Vector3.ONE*(r+1.6)).ceil()).min(Vector3i(nx-1,ny-1,nz-1))
	var gone=0.0
	for z in range(lo.z,hi.z+1):
		var dz=(z-q.z)*(z-q.z)
		for y in range(lo.y,hi.y+1):
			var dy=dz+(y-q.y)*(y-q.y)
			var o=(z*ny+y)*nx
			for x in range(lo.x,hi.x+1):
				var old=field[o+x]
				if old==0:continue
				var d=sqrt(dy+(x-q.x)*(x-q.x))-r
				if d>2.7:continue
				if rough>0:d+=(((x*73856093)^(y*19349663)^(z*83492791))&255)/255.0*rough*2-rough
				var v=clampi(int(128.0+d*SCALE),0,255)
				if v<old:
					field[o+x]=v
					if y>=2:gone+=clampf((old-104)/48.0,0,1)-clampf((v-104)/48.0,0,1)
	left-=gone
	if gone>0:
		var a=(lo-Vector3i.ONE*2).max(Vector3i.ZERO)/CHUNK
		var b=(hi+Vector3i.ONE).min(Vector3i(nx-1,ny-1,nz-1))/CHUNK
		for z in range(a.z,b.z+1):
			for y in range(a.y,b.y+1):
				for x in range(a.x,b.x+1):dirty[Vector3i(x,y,z)]=true
	return gone

func eaten():
	return clampf(1.0-left/maxf(1.0,total),0.0,1.0)

func pack():
	return [nx,ny,nz,left,total,field.compress(FileAccess.COMPRESSION_ZSTD)]

func unpack(data):
	if data[0]!=nx or data[1]!=ny or data[2]!=nz:return false
	var raw=data[5].decompress(nx*ny*nz,FileAccess.COMPRESSION_ZSTD)
	if raw.size()!=nx*ny*nz:return false
	field=raw
	left=data[3]
	total=data[4]
	mark_all()
	return true

func busy():
	return not dirty.is_empty() or not running.is_empty()

func _process(_dt):
	lock.lock()
	var done=results
	results=[]
	lock.unlock()
	for r in done:
		WorkerThreadPool.wait_for_task_completion(r[3])
		pending-=1
		if r[0]!=stamp:continue
		running.erase(r[1])
		show_chunk(r[1],r[2])
	for key in dirty.keys():
		if running.size()>=6:break
		if running.has(key):continue
		dirty.erase(key)
		running[key]=true
		var job=[stamp,key,null,-1]
		pending+=1
		job[3]=WorkerThreadPool.add_task(work.bind(job,field,[nx,ny,nz],origin,[shape,R,H]))

func work(job,bytes,size,base,form):
	job[2]=mesh_chunk(bytes,size,base,form,job[1]*CHUNK)
	lock.lock()
	results.append(job)
	lock.unlock()

func _exit_tree():finish()

func finish():
	# Also counts jobs of earlier loaves, so no worker outlives the scene.
	stamp+=1
	dirty.clear()
	running.clear()
	while pending>0:
		lock.lock()
		var done=results
		results=[]
		lock.unlock()
		for r in done:
			WorkerThreadPool.wait_for_task_completion(r[3])
			pending-=1
		OS.delay_msec(1)

func show_chunk(key,arrays):
	if arrays==null:
		if chunks.has(key):
			chunks[key][0].queue_free()
			chunks.erase(key)
		return
	if not chunks.has(key):
		var m=MeshInstance3D.new()
		add_child(m)
		var form=ConcavePolygonShape3D.new()
		form.backface_collision=true
		var body=StaticBody3D.new()
		m.add_child(body)
		var c=CollisionShape3D.new()
		c.shape=form
		body.add_child(c)
		chunks[key]=[m,form]
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays[0])
	mesh.surface_set_material(0,material)
	chunks[key][0].mesh=mesh
	chunks[key][1].set_faces(arrays[1])

static func mesh_chunk(d,size,base,form,start):
	var w=size[0]
	var ph=size[1]
	var plane=w*ph
	var s=CHUNK+1
	var ids=PackedInt32Array()
	ids.resize(s*s*s)
	ids.fill(-1)
	var verts=PackedVector3Array()
	var norms=PackedVector3Array()
	var cols=PackedColorArray()
	for cz in s:
		var z=start.z+cz-1
		if z<0 or z>=size[2]-1:continue
		for cy in s:
			var y=start.y+cy-1
			if y<0 or y>=ph-1:continue
			for cx in s:
				var x=start.x+cx-1
				if x<0 or x>=w-1:continue
				var o=(z*ph+y)*w+x
				var a=d[o]
				var b=d[o+1]
				var c=d[o+w]
				var e=d[o+w+1]
				var f=d[o+plane]
				var g=d[o+plane+1]
				var h=d[o+plane+w]
				var i=d[o+plane+w+1]
				var n=int(a>128)+int(b>128)+int(c>128)+int(e>128)+int(f>128)+int(g>128)+int(h>128)+int(i>128)
				if n==0 or n==8:continue
				# Average of all edge crossings places the vertex on the smooth surface.
				var p=Vector3.ZERO
				var k=0
				if (a>128)!=(b>128):p+=Vector3((128.0-a)/(b-a),0,0);k+=1
				if (c>128)!=(e>128):p+=Vector3((128.0-c)/(e-c),1,0);k+=1
				if (f>128)!=(g>128):p+=Vector3((128.0-f)/(g-f),0,1);k+=1
				if (h>128)!=(i>128):p+=Vector3((128.0-h)/(i-h),1,1);k+=1
				if (a>128)!=(c>128):p+=Vector3(0,(128.0-a)/(c-a),0);k+=1
				if (b>128)!=(e>128):p+=Vector3(1,(128.0-b)/(e-b),0);k+=1
				if (f>128)!=(h>128):p+=Vector3(0,(128.0-f)/(h-f),1);k+=1
				if (g>128)!=(i>128):p+=Vector3(1,(128.0-g)/(i-g),1);k+=1
				if (a>128)!=(f>128):p+=Vector3(0,0,(128.0-a)/(f-a));k+=1
				if (b>128)!=(g>128):p+=Vector3(1,0,(128.0-b)/(g-b));k+=1
				if (c>128)!=(h>128):p+=Vector3(0,1,(128.0-c)/(h-c));k+=1
				if (e>128)!=(i>128):p+=Vector3(1,1,(128.0-e)/(i-e));k+=1
				p=p/k+Vector3(x,y,z)
				var nor=-Vector3(b+e+g+i-a-c-f-h,c+e+h+i-a-b-f-g,f+g+h+i-a-b-c-e)
				nor=nor.normalized() if nor.length_squared()>0 else Vector3.UP
				# Baked occlusion: how much cheese stands in front of this point.
				var shade=0.0
				for step in [1.6,3.2,5.4,8.0]:
					var q=p+(nor*.75+Vector3.UP*.45)*step
					var qx=roundi(q.x)
					var qy=roundi(q.y)
					var qz=roundi(q.z)
					if qx>=0 and qy>=0 and qz>=0 and qx<w and qy<ph and qz<size[2] and d[(qz*ph+qy)*w+qx]>128:shade+=.25
				ids[(cz*s+cy)*s+cx]=verts.size()
				verts.append(p+base)
				norms.append(nor)
				var rind=outline(form[0],form[1],form[2],p+base)
				cols.append(Color(clampf(.5+rind*.2,0,1),1.0-shade,.5))
	if verts.is_empty():return null
	var tris=PackedInt32Array()
	for cz in range(1,s):
		var z=start.z+cz-1
		if z>=size[2]-1:break
		for cy in range(1,s):
			var y=start.y+cy-1
			if y>=ph-1:break
			for cx in range(1,s):
				var x=start.x+cx-1
				if x>=w-1:break
				var o=(z*ph+y)*w+x
				var here=d[o]>128
				var v=(cz*s+cy)*s+cx
				if here!=(d[o+1]>128):quad(tris,ids,v,v-s,v-s-s*s,v-s*s,here)
				if here!=(d[o+w]>128):quad(tris,ids,v,v-s*s,v-s*s-1,v-1,here)
				if here!=(d[o+plane]>128):quad(tris,ids,v,v-1,v-1-s,v-s,here)
	if tris.is_empty():return null
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=norms
	arrays[Mesh.ARRAY_COLOR]=cols
	arrays[Mesh.ARRAY_INDEX]=tris
	var faces=PackedVector3Array()
	faces.resize(tris.size())
	for i in tris.size():faces[i]=verts[tris[i]]
	return [arrays,faces]

static func quad(tris,ids,a,b,c,e,flip):
	var i=ids[a]
	var j=ids[b]
	var k=ids[c]
	var l=ids[e]
	if i<0 or j<0 or k<0 or l<0:return
	if flip:tris.append_array([i,k,j,i,l,k])
	else:tris.append_array([i,j,k,i,k,l])
