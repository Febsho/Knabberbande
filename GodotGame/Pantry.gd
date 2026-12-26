extends Node3D
const HUB=Vector3(32,0,124)
const LIMIT=320.0
const STATIONS=[Vector3(-130,0,89),Vector3(-174,0,-169),Vector3(96,0,-244),Vector3(248,0,55),Vector3(61,0,207)]
const NAMES=["Nussecke","Marmeladenregal","Milchkammer","Fasslager","Brotkiste"]
var f=preload("res://Factory.gd").new()
var rng=RandomNumberGenerator.new()
var blockers=[]
var deposits=[]
var station_pos=[]
var floor_mat=ShaderMaterial.new()

func ground(_p):
	return 0.0

func build(env):
	rng.seed=17732
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("fbd090")
	env.ambient_light_color=Color("ffefe9")
	env.ambient_light_energy=0.48
	env.fog_enabled=true
	env.fog_light_color=Color("a3828b")
	env.fog_density=0.00215
	var ground_plane=MeshInstance3D.new()
	ground_plane.mesh=PlaneMesh.new()
	ground_plane.mesh.size=Vector2(820,820)
	floor_mat.shader=preload("res://Planks.gdshader")
	ground_plane.material_override=floor_mat
	add_child(ground_plane)
	for i in 23:
		var a=i*TAU/23
		var rack=f.asset(self,"Shelf"+str((i*5)%3),Vector3(sin(a),0,cos(a))*340)
		rack.rotation.y=a+PI
		no_shadow(rack)
	var ceiling=f.box(self,"4f2821",0,137,0,780,3,780)
	ceiling.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(-3,4):
		var beam=f.box(self,"79412a",i*90,128,0,8,15,725)
		beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for j in range(-2,3):
			if i*i+j*j<=10:
				var lamp=f.asset(self,"Lamp",Vector3(i*90,84,108*j))
				no_shadow(lamp)
	station(HUB,0)
	for i in STATIONS.size():
		var p=STATIONS[i]
		station(p,i+1)
		for j in range(83,int(p.length())-12,16):
			var q=p.normalized()*j
			f.asset(self,"Beacon",q+Vector3(-q.z,0,q.x).normalized()*4.6)
		for j in 6:
			var dir=Vector3(sin(j*PI/3),0,cos(j*PI/3))
			deposits.append(f.asset(self,"Ore",p+dir*(26+j*4)))
	for j in 74:
		var a=j*2.4
		var r=rng.randf_range(105,300)
		var p=Vector3(sin(a)*r,0,cos(a)*r)
		var size=rng.randf_range(.43,1.26)
		if clear_aisle(p,11*size):
			var barrel=f.asset(self,"Barrel",p)
			barrel.scale=Vector3.ONE*size
			blockers.append(Vector3(p.x,p.z,10.7*size))
	for j in 180:
		var a=rng.randf()*TAU
		var p=Vector3(sin(a),0,cos(a))*rng.randf_range(68,310)
		var crumb=f.asset(self,"Rock",p)
		crumb.scale=Vector3.ONE*rng.randf_range(.13,.74)
		crumb.find_child("Hull_*",true,false).material_override=crumb_material()

var golden
func crumb_material():
	if not golden:
		golden=StandardMaterial3D.new()
		golden.albedo_color=Color("ffb12b")
	return golden

func no_shadow(node):
	for part in node.find_children("*","MeshInstance3D",true,false):
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func clear_aisle(p,size):
	for site in station_pos:
		if p.distance_to(site)<size+26:return false
		if p.distance_to(Geometry3D.get_closest_point_to_segment(p,Vector3.ZERO,site))<size+12:return false
	for chunk in deposits:
		if p.distance_to(chunk.position)<size+9:return false
	for b in blockers:
		if p.distance_to(Vector3(b.x,0,b.y))<b.z+size+5:return false
	return abs(p.x)>size+16 or p.z<0

func station(p,id):
	var house=f.asset(self,"Hub",p)
	house.rotation.y=atan2(-p.x,-p.z) if id else -0.65
	station_pos.append(p)
	var sign=Label3D.new()
	house.add_child(sign)
	sign.position=Vector3(0,7.53,-.71)
	sign.text=NAMES[id-1].to_upper() if id else "MÄUSEBAU"
	sign.font_size=82
	sign.pixel_size=.009 if sign.text.length()<12 else .0068
	sign.outline_size=0
	sign.modulate=Color("fff0b5")
	if id:
		var tower=f.asset(house,"Landmark"+str(id),Vector3(-15,0,-8))
		var v=tower.global_position
		blockers.append(Vector3(v.x,v.z,4.7))
	else:
		f.asset(house,"Panel",Vector3(-13,0,-6))
		var v=house.to_global(Vector3(-13,0,-6))
		blockers.append(Vector3(v.x,v.z,2.4))
	for k in range(-2,3):
		var wall=house.to_global(Vector3(4*k,0,-5.7))
		blockers.append(Vector3(wall.x,wall.z,3.8 if abs(k)<2 else 2.8))

func resolve(pos,pad):
	for obstacle in blockers:
		var diff=Vector3(pos.x-obstacle.x,0,pos.z-obstacle.y)
		if diff.length()<obstacle.z+pad:
			pos+=diff.normalized()*(obstacle.z+pad-diff.length())
	return pos.limit_length(LIMIT)

func pack(pilot):
	f.asset(pilot,"Pack",Vector3(0,0.88,-0.61))
