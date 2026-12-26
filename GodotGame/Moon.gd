extends Node3D
const HUB=Vector3(26,0,49)
const LIMIT=320.0
const STATIONS=[Vector3(-130,0,89),Vector3(-174,0,-169),Vector3(96,0,-244),Vector3(248,0,55),Vector3(61,0,207)]
const NAMES=["Westdock","Funkturm","Eisbruch","Ostwerft","Südkamm"]
const WHITE="e3e5e6"
const DARK="263145"
const ORANGE="ff6b22"
const LIGHT="72eeff"
const METAL="687288"
var f=preload("res://Factory.gd").new()
var rng=RandomNumberGenerator.new()
var hills=FastNoiseLite.new()
var blockers=[]
var craters=[]
var deposits=[]
var masts=[]
var station_pos=[]
var sky_material

func height(x,z):
	var r=Vector2(x,z).length()
	if r<65:return 0.0
	var h=hills.get_noise_2d(x,z)*24.0+sin(z*0.044+x*0.017)*3
	for c in craters:
		var s=Vector2(x-c.x,z-c.y).length()/c.z
		if s<1.25:
			h+=c.z*(0.15*exp(-pow(abs(s-0.9)*6,2.0))-0.22*(1-smoothstep(0.52,0.93,s)))
	h*=smoothstep(65,118,r)
	for p in STATIONS:
		var dist=Vector2(x-p.x,z-p.z).length()
		if dist<38:h*=smoothstep(13,38,dist)
	if r>303:h+=smoothstep(303,392,r)*(43+47*abs(hills.get_noise_2d(x*1.6,z*1.6)))
	return h

func ground(p):
	# Interpolate on the same triangles used to draw the terrain.
	var x=floor(p.x/3)*3
	var z=floor(p.z/3)*3
	var a=(p.x-x)/3
	var b=(p.z-z)/3
	if a+b<1:return height(x,z)*(1-a-b)+height(x+3,z)*a+height(x,z+3)*b
	return height(x+3,z+3)*(a+b-1)+height(x+3,z)*(1-b)+height(x,z+3)*(1-a)

func build(env):
	rng.seed=17732
	hills.seed=712
	hills.frequency=0.0095
	hills.fractal_octaves=4
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	sky_material=ShaderMaterial.new()
	sky_material.shader=preload("res://Orbit.gdshader")
	env.sky.sky_material=sky_material
	env.ambient_light_color=Color("cad3ff")
	env.ambient_light_energy=0.47
	env.fog_enabled=true
	env.fog_light_color=Color("8693bf")
	env.fog_density=0.00155
	env.fog_sky_affect=0.0
	for j in 17:
		var a=j*2.4
		var r=rng.randf_range(105,310)
		craters.append(Vector3(r*sin(a),r*cos(a),rng.randf_range(15,48)))
	land()
	station(HUB,0)
	for i in STATIONS.size():
		var p=STATIONS[i]
		station(p,i+1)
		trail(p)
		for j in 6:
			var dir=Vector3(sin(j*PI/3),0,cos(j*PI/3))
			var v=p+dir*(26+j*4)
			v.y=ground(v)
			var chunk=f.pivot(self,v.x,v.y,v.z)
			for k in 4:
				var ore=f.tube(chunk,["f7a930","ffd94a","ffe581","ffad38"][k],sin(k*2),0.56,cos(k*2),0.78,2.2+k*0.45,0.39)
				ore.rotation.z=sin(k*2)*0.43
			f.ball(chunk,LIGHT,0,3.8,0,0.23)
			deposits.append(chunk)
	scatter()

func land():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const W=301
	for z in W:
		for x in W:
			var p=Vector3((x-150)*3,0,(z-150)*3)
			p.y=height(p.x,p.z)
			var v=clamp(0.52+p.y*0.005+rng.randf_range(-0.027,0.027),0.28,0.84)
			st.set_color(Color(v,v,v))
			st.add_vertex(p)
	for z in W-1:
		for x in W-1:
			var i=x+z*W
			for n in [i,i+1,i+W,i+W,i+1,i+W+1]:st.add_index(n)
	st.generate_normals()
	var terrain=MeshInstance3D.new()
	terrain.mesh=st.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://Dust.gdshader")
	var tex=NoiseTexture2D.new()
	tex.seamless=true
	tex.noise=FastNoiseLite.new()
	tex.noise.frequency=0.065
	mat.set_shader_parameter("grain",tex)
	terrain.material_override=mat
	add_child(terrain)

func scatter():
	var geo=SphereMesh.new()
	geo.radial_segments=6
	geo.rings=3
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	geo.material=mat
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=geo
	mm.instance_count=6500
	for j in mm.instance_count:
		var a=rng.randf()*TAU
		var r=rng.randf_range(25,356)
		var p=Vector3(sin(a)*r,0,cos(a)*r)
		var size=rng.randf_range(0.07,0.62)
		if j%14==0 and r>75:size=rng.randf_range(1.5,6)
		for s in STATIONS+[HUB]:
			if p.distance_to(s)<15:size*=0.025
		if size>2:
			for ore in deposits:
				if Vector2(ore.position.x-p.x,ore.position.z-p.z).length()<8:size=0.25
			for site in STATIONS:
				var along=p.dot(site.normalized())
				if along>0 and along<site.length() and abs(p.cross(site.normalized()).y)<7:size=0.25
		p.y=ground(p)
		var basis=Basis(Vector3.UP,a).scaled(Vector3(size*1.6,size*0.76,size))
		mm.set_instance_transform(j,Transform3D(basis,p))
		var lum=rng.randf_range(0.35,0.76)
		mm.set_instance_color(j,Color(lum,lum,lum+0.07))
		if size>2:blockers.append(Vector3(p.x,p.z,size*0.52))
	var rocks=MultiMeshInstance3D.new()
	rocks.multimesh=mm
	add_child(rocks)

func stripe(p,c,x,y,z,w,h,d):
	return f.box(p,c,x,y,z,w,h,d)

func lettering(p,text,x,y,z,sz):
	var label=Label3D.new()
	p.add_child(label)
	label.position=Vector3(x,y,z)
	label.text=text
	label.font_size=82
	label.pixel_size=sz
	label.outline_size=0
	label.modulate=Color("eefaff")
	return label

func station(p,id):
	var dock=f.pivot(self,p.x,0,p.z)
	dock.rotation.y=atan2(-p.x,-p.z) if id else -0.65
	station_pos.append(p)
	panels(dock)
	if id:landmark(dock,id)
	f.tube(dock,METAL,0,-0.05,0,8.5,0.22,8.5)
	f.tube(dock,DARK,0,0.08,0,8.1,0.09,8.1)
	for k in 24:
		var s=f.pivot(dock)
		s.rotation.y=k*TAU/24
		stripe(s,ORANGE,0,0.15,7.58,1.28,0.035,0.29)
	var h=f.pivot(dock,0,0,-5.7)
	if id:
		stripe(h,DARK,0,7.36,3.1,10.4,1.45,0.14)
		lettering(h,NAMES[id-1].to_upper(),0,7.37,3.22,0.011)
	blockers.append(Vector3(h.global_position.x,h.global_position.z,3.8))
	stripe(h,DARK,0,3.36,0,12,6.6,6)
	stripe(h,WHITE,0,3.5,0,12.25,5.63,6.13)
	stripe(h,[ORANGE,"00c6ba","4675ed","64ddff","e5444b","ebb213"][id],0,5.8,0,12.4,0.45,6.2)
	stripe(h,DARK,0,4.52,0,12.47,1.42,6.25)
	for k in range(-4,5):
		stripe(h,"426687",k*1.25,4.58,3.14,1.12,1.04,0.05)
		stripe(h,LIGHT,k*1.25,5.03,3.18,1.1,0.06,0.05)
	stripe(h,DARK,0,1.81,3.12,4.2,3.65,0.3)
	stripe(h,ORANGE,0,1.63,3.31,3.73,3.16,0.16)
	stripe(h,DARK,0,1.63,3.45,0.09,3.16,0.12)
	stripe(h,LIGHT,0,3.45,3.34,3.6,0.12,0.12)
	for k in [-1,1]:
		stripe(h,METAL,5.7*k,3.45,0,0.45,7.1,6.4)
		stripe(h,DARK,k*3.93,2.1,3.09,2.6,1.45,0.12)
		lettering(h,"%02d"%id if k==-1 else "K / B",k*3.93,2.14,3.18,0.012)
		var tank=f.pivot(h,7.6*k,0,0)
		f.tube(tank,WHITE,0,2.7,0,1.42,5.1)
		f.ball(tank,WHITE,0,5.2,0,1.42,0.8,1.42)
		for y in [0.6,3.95,4.56]:f.tube(tank,ORANGE if y>3 else DARK,0,y,0,1.48,0.32)
		blockers.append(Vector3(tank.global_position.x,tank.global_position.z,1.65))
	var tower=f.pivot(h,-3,6.6,0)
	f.tube(tower,DARK,0,2.8,0,0.24,6,0.1)
	f.ball(tower,ORANGE,0,6,0,0.29)
	for y in [1.0,2.4,3.8]:stripe(tower,WHITE,0,y,0,2.8-y*0.3,0.15,0.22)
	var dish=f.pivot(h,2.3,7.35,0)
	f.tube(h,METAL,2.3,7,0,0.57,1.5)
	var tilt=f.pivot(dish)
	tilt.rotation.x=0.97
	f.tube(tilt,WHITE,0,0.6,0,0.38,1,2.15)
	f.tube(tilt,"8599ae",0,1.105,0,1.94,0.05)
	f.tube(tilt,DARK,0,1.72,0,0.085,1.32)
	f.ball(tilt,ORANGE,0,2.4,0,0.23)
	masts.append(dish)
	for k in [-1,1]:
		var beacon=f.pivot(dock,k*5.7,0,3.5)
		f.tube(beacon,ORANGE,0,1.05,0,0.16,2.1)
		f.tube(beacon,LIGHT,0,2.23,0,0.2,0.38)

func trail(p):
	var v=p.normalized()
	var across=Vector3(-v.z,0,v.x)
	for j in range(38,int(p.length())-10,9):
		for k in [-1,1]:
			var q=v*j+across*k*3.8
			q.y=ground(q)
			var peg=f.pivot(self,q.x,q.y,q.z)
			f.tube(peg,METAL,0,0.42,0,0.095,1.1)
			f.tube(peg,ORANGE,0,1,0,0.13,0.22)
			f.tube(peg,LIGHT,0,1.18,0,0.11,0.14)

func resolve(pos,pad):
	for obstacle in blockers:
		var diff=Vector3(pos.x-obstacle.x,0,pos.z-obstacle.y)
		if diff.length()<obstacle.z+pad:
			pos+=diff.normalized()*(obstacle.z+pad-diff.length())
	return pos.limit_length(LIMIT)

func pack(pilot):
	var pack_node=f.pivot(pilot,0,0.88,-0.61,"Air")
	stripe(pack_node,DARK,0,0,0,0.94,0.99,0.42)
	stripe(pack_node,WHITE,0,0,-0.14,0.82,0.88,0.3)
	stripe(pack_node,ORANGE,0,0.21,-0.305,0.83,0.13,0.04)
	stripe(pack_node,DARK,0,-0.08,-0.31,0.54,0.25,0.04)
	for k in 4:stripe(pack_node,LIGHT,-0.17+0.115*k,-0.08,-0.34,0.07,0.1,0.025)
	for k in [-1,1]:
		f.tube(pack_node,METAL,k*0.52,0,0,0.14,0.78)
		f.tube(pack_node,ORANGE,k*0.52,0.18,0,0.15,0.17)
		f.ball(pack_node,WHITE,k*0.52,0.38,0,0.14)
		f.ball(pack_node,DARK,k*0.52,-0.38,0,0.14)
	f.tube(pack_node,DARK,0.5,0.69,0,0.023,0.72)
	f.ball(pack_node,LIGHT,0.5,1.05,0,0.063)

func panels(dock):
	for j in 3:
		var pole=f.pivot(dock,11+j*5.2,0,-0.6)
		pole.position.y=ground(pole.global_position)
		var pt=pole.global_position
		blockers.append(Vector3(pt.x,pt.z,1.7))
		f.tube(pole,METAL,0,1.5,0,0.24,3)
		var panel=f.pivot(pole,0,3.2,0)
		panel.rotation.x=-0.71
		stripe(panel,METAL,0,0,0,5,3.5,0.17)
		for a in 5:
			for b in 3:stripe(panel,"233867",(a-2)*0.98,(b-1)*1.13,0.12,0.92,1.07,0.08)

func landmark(dock,id):
	var tower=f.pivot(dock,-13,0,-8)
	tower.position.y=ground(tower.global_position)
	var v=tower.global_position
	blockers.append(Vector3(v.x,v.z,3.8))
	var c=[ORANGE,"00c6ba","4675ed","64ddff","e5444b","ebb213"][id]
	f.tube(tower,DARK,0,0.28,0,4,0.84)
	match id:
		1:
			for i in 3:
				var x=2*sin(i*TAU/3)
				var z=2*cos(i*TAU/3)
				f.tube(tower,WHITE,x,6,z,1.66,12)
				for y in [2,9,10]:f.tube(tower,c,x,y,z,1.7,0.38)
				f.ball(tower,METAL,x,12,z,1.65,0.94,1.65)
		2:
			f.tube(tower,METAL,0,14,0,2.52,28,0.2)
			for i in 6:
				var y=4+i*4
				f.tube(tower,c,0,y,0,3.2-i*0.39,0.68)
				stripe(tower,WHITE,0,y+1,0,12-i,0.44,0.5)
			f.ball(tower,ORANGE,0,28,0,0.75)
		3:
			for j in 12:
				var spike=f.tube(tower,"83e7ff" if j%2 else "539ac5",2.4*sin(j),3,2.4*cos(j),1.2,9+j,0.28)
				spike.rotation.z=-sin(j)*0.43
		4:
			stripe(tower,c,0,8,0,2,16,2)
			stripe(tower,WHITE,5.5,16,0,24,1.3,1.88)
			stripe(tower,DARK,-5,15,0,4.3,3.9,3.6)
			f.tube(tower,METAL,13,12,0,0.09,7)
			stripe(tower,c,13,8,0,5,2.3,2.5)
		5:
			f.tube(tower,WHITE,0,7,0,2.2,14)
			f.tube(tower,c,0,16,0,2.2,4,0)
			f.tube(tower,DARK,0,12,0,2.25,1.15)
			for j in 3:
				var fin=f.pivot(tower)
				fin.rotation.y=j*TAU/3
				stripe(fin,c,2,3.2,0,1.5,5.7,0.36).rotation.z=0.36
