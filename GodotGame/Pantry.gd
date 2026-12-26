extends Node3D
# The breakfast table: a round tabletop with cloth, the mouse house, trading post and giant clutter.
const TABLE=104.0
const HUB=Vector3(0,0,68)
const HOPPER=Vector3(12,0,53)
const CUSHION=Vector3(-12,0,55)
const TRAP=Vector3(-24,0,47)
var f=preload("res://Factory.gd").new()
var rng=RandomNumberGenerator.new()
var table_mat=ShaderMaterial.new()
var dial
var trap_arm
var needles=[]
var windows

func solid(shape,at,turn=0.0):
	var body=StaticBody3D.new()
	add_child(body)
	body.position=at
	body.rotation.y=turn
	var c=CollisionShape3D.new()
	c.shape=shape
	body.add_child(c)
	return body

func block(size,at,turn=0.0):
	var s=BoxShape3D.new()
	s.size=size
	return solid(s,at,turn)

func drum(r,h,at):
	var s=CylinderShape3D.new()
	s.radius=r
	s.height=h
	return solid(s,at+Vector3.UP*h*.5)

func no_shadow(node):
	for part in node.find_children("*","GeometryInstance3D",true,false):
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build(env):
	rng.seed=17732
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("55304a")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b9a4e0")
	env.ambient_light_energy=.55
	env.fog_enabled=true
	env.fog_light_color=Color("8a5a6c")
	env.fog_density=.0021
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.12
	env.tonemap_white=1.6
	env.glow_enabled=true
	env.glow_intensity=.5
	env.glow_bloom=.04
	env.glow_hdr_threshold=1.0
	table_mat.shader=preload("res://Planks.gdshader")
	var top=f.tube(self,"9c502d",0,-2,0,TABLE,4)
	top.mesh.radial_segments=96
	top.material_override=table_mat
	var trim=MeshInstance3D.new()
	trim.mesh=TorusMesh.new()
	trim.mesh.inner_radius=TABLE-1.6
	trim.mesh.outer_radius=TABLE+1.6
	trim.mesh.rings=96
	add_child(trim)
	trim.position.y=-1.7
	trim.material_override=f.part(self,BoxMesh.new(),"6b3422",0,-9,0).material_override
	f.tube(self,"6b3422",0,-34,0,16,60,10)
	drum(TABLE+1,4,Vector3(0,-4,0))
	var ground=MeshInstance3D.new()
	ground.mesh=PlaneMesh.new()
	ground.mesh.size=Vector2(900,900)
	ground.position.y=-64
	var tiles=ShaderMaterial.new()
	tiles.shader=preload("res://Tiles.gdshader")
	ground.material_override=tiles
	add_child(ground)
	for i in 20:
		var a=i*TAU/20
		var rack=f.asset(self,"Shelf"+str((i*5)%3),Vector3(sin(a),0,cos(a))*300+Vector3.DOWN*64)
		rack.rotation.y=a+PI
		no_shadow(rack)
	var ceiling=f.box(self,"4f2821",0,112,0,780,3,780)
	ceiling.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(-3,4):
		var beam=f.box(self,"79412a",i*90,104,0,8,13,725)
		beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for j in range(-2,3):
			if i*i+j*j<=8 and (i or j):
				var lamp=f.asset(self,"Lamp",Vector3(i*80,62,90*j))
				no_shadow(lamp)
	home()
	clutter()
	motes()

func home():
	var house=f.asset(self,"Hub",HUB)
	house.rotation.y=PI
	block(Vector3(15.5,16,7.4),HUB+Vector3(0,8,5.7))
	for k in [-1,1]:block(Vector3(3,5,3),HUB+Vector3(k*8.46,2.5,4))
	var sign=Label3D.new()
	house.add_child(sign)
	sign.position=Vector3(0,7.53,-.71)
	sign.text="MÄUSEBAU"
	sign.font=preload("res://Fonts/Fredoka.ttf")
	sign.font_size=96
	sign.pixel_size=.0092
	sign.outline_size=0
	sign.modulate=Color("fff0b5")
	windows=OmniLight3D.new()
	add_child(windows)
	windows.position=HUB+Vector3(0,4.5,-3)
	windows.light_color=Color("ffc36b")
	windows.light_energy=2.4
	windows.omni_range=17
	var hopper=f.asset(self,"Hopper",HOPPER)
	hopper.rotation.y=PI-.35
	dial=hopper.find_child("Dial*",true,false)
	block(Vector3(6.4,1.2,5),HOPPER,PI-.35)
	block(Vector3(5,5,3.6),HOPPER+Vector3.UP*2.5,PI-.35)
	label(hopper,"KRÜMELWAAGE",Vector3(0,6.4,-.3))
	f.asset(self,"Cushion",CUSHION)
	drum(2.9,2.7,CUSHION)
	var trap=f.asset(self,"Trap",TRAP)
	trap.rotation.y=aim(TRAP)
	trap_arm=trap.find_child("Arm*",true,false)
	block(Vector3(5,1,8.6),TRAP,aim(TRAP))
	label(trap,"MAUSKATAPULT",Vector3(0,4,0))

func aim(p):
	return atan2(p.x,p.z)

func label(parent,text,at):
	var l=Label3D.new()
	parent.add_child(l)
	l.text=text
	l.font=preload("res://Fonts/Fredoka.ttf")
	l.font_size=72
	l.pixel_size=.011
	l.outline_size=20
	l.outline_modulate=Color("3a201a")
	l.modulate=Color("ffe9a8")
	l.position=at
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	return l

func trophies(n):
	while needles.size()>n:needles.pop_back().queue_free()
	while needles.size()<n:
		var i=needles.size()
		var a=i*2.4
		var pin=f.asset(self,"Needle",CUSHION+Vector3(sin(a)*(.4+i*.12),4.6,cos(a)*(.4+i*.12)))
		pin.rotation=Vector3(cos(a)*.35,0,-sin(a)*.35)
		pin.scale=Vector3.ONE*.8
		needles.append(pin)

func clutter():
	# Human-sized things look wonderfully huge around mice.
	var props=[["Thimble",7,Vector3(-70,3.8,42)],["Dice",8,Vector3(74,4,30)],["Marble",9,Vector3(-83,5.4,-14)],["Button",11,Vector3(60,1.1,-62)],["Coin",9,Vector3(-52,.7,-70)],["Spoon",15,Vector3(5,1.6,-88)],["Dice",6,Vector3(66,3,40)],["Duck",9,Vector3(84,4.4,-28)],["Marble",6,Vector3(-76,3.6,-29)]]
	for v in props:
		var n=f.asset(self,v[0],v[2])
		n.scale=Vector3.ONE*v[1]
		n.rotation.y=v[2].x*.3
		if v[0] in ["Button","Coin"]:n.rotation.x=PI/2
		if v[0]=="Spoon":n.rotation=Vector3(-PI/2,PI/2,0)
		if v[0] in ["Button","Coin"]:drum(v[1]*.78,v[1]*.2,Vector3(v[2].x,0,v[2].z))
		elif v[0]=="Dice":block(Vector3.ONE*v[1],v[2],n.rotation.y)
		elif v[0]=="Spoon":block(Vector3(v[1]*2.7,2.4,v[1]*.5),v[2]-Vector3.UP)
		elif v[0]=="Thimble":drum(v[1]*.62,v[1]*1.1,Vector3(v[2].x,0,v[2].z))
		else:
			var s=SphereShape3D.new()
			s.radius=v[1]*.6
			solid(s,v[2])
	for v in [[-66,66,.62],[-58,77,.45],[92,8,.55],[-94,20,.5],[36,-88,.6],[-28,-92,.5],[52,78,.6]]:
		var p=Vector3(v[0],0,v[1])
		var b=f.asset(self,"Barrel",p)
		b.scale=Vector3.ONE*v[2]
		drum(11*v[2],37*v[2],p)
	for i in 10:
		var a=PI+(i-4.5)*.34+.17
		if absf(sin(a))<.1:continue
		var p=Vector3(sin(a)*-60,0,cos(a)*-60)
		var lamp=f.asset(self,"Beacon",p)
		lamp.scale=Vector3.ONE*1.5
	for j in 90:
		var a=rng.randf()*TAU
		var crumb=f.asset(self,"Heap" if j%6==0 else "Rock",Vector3(sin(a),0,cos(a))*rng.randf_range(44,100))
		crumb.scale=Vector3.ONE*rng.randf_range(.2,.7)*(2.2 if j%6==0 else 1.0)
		crumb.rotation.y=a*7
		if j%6:crumb.find_child("Hull_*",true,false).material_override=golden()

var gold_mat
func golden():
	if not gold_mat:
		gold_mat=StandardMaterial3D.new()
		gold_mat.albedo_color=Color("ffb12b")
	return gold_mat

func motes():
	var e=CPUParticles3D.new()
	add_child(e)
	e.amount=140
	e.lifetime=14
	e.preprocess=14
	e.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	e.emission_box_extents=Vector3(80,22,80)
	e.position.y=22
	e.gravity=Vector3.ZERO
	e.direction=Vector3(1,.2,.3)
	e.spread=180
	e.initial_velocity_min=.3
	e.initial_velocity_max=1.2
	var s=SphereMesh.new()
	s.radial_segments=4
	s.rings=2
	s.radius=.07
	s.height=.14
	e.mesh=s
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=Color("ffe7b0")
	e.material_override=m
	e.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
