extends Node3D
# Short-lived juice: crumb bursts, homing pellets, floating numbers, rings and shock waves.
var g
var pellets=[]
var texts=[]
var meshes={}
var mats={}
const FONT=preload("res://Fonts/Fredoka.ttf")

func mat(c,glow=0.0):
	var key=str(c)+str(glow)
	if not mats.has(key):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(c)
		m.roughness=.6
		if glow>0:
			m.emission_enabled=true
			m.emission=Color(c)
			m.emission_energy_multiplier=glow
		mats[key]=m
	return mats[key]

func crumb():
	if not meshes.has("crumb"):
		var s=SphereMesh.new()
		s.radial_segments=5
		s.rings=2
		s.radius=.5
		s.height=.85
		meshes["crumb"]=s
	return meshes["crumb"]

func burst(p,color,n=12,speed=6.0,size=.22,glow=0.0):
	if not is_inside_tree():return
	var e=CPUParticles3D.new()
	add_child(e)
	e.position=p
	e.one_shot=true
	e.explosiveness=.96
	e.amount=n
	e.lifetime=.8
	e.mesh=crumb()
	e.material_override=mat(color,glow)
	e.direction=Vector3.UP
	e.spread=78
	e.initial_velocity_min=speed*.45
	e.initial_velocity_max=speed
	e.gravity=Vector3(0,-19,0)
	e.angular_velocity_min=-500
	e.angular_velocity_max=500
	e.scale_amount_min=size*.5
	e.scale_amount_max=size*1.4
	var c=Curve.new()
	c.add_point(Vector2(0,1))
	c.add_point(Vector2(.65,.9))
	c.add_point(Vector2(1,0))
	e.scale_amount_curve=c
	e.emitting=true
	e.finished.connect(e.queue_free)

func puff(p,color="fff2d8",n=8,size=.7):
	var e=CPUParticles3D.new()
	add_child(e)
	e.position=p
	e.one_shot=true
	e.explosiveness=.9
	e.amount=n
	e.lifetime=.55
	var s=SphereMesh.new()
	s.radial_segments=8
	s.rings=4
	e.mesh=s
	e.material_override=mat(color)
	e.direction=Vector3.UP
	e.spread=88
	e.initial_velocity_min=1.5
	e.initial_velocity_max=4
	e.gravity=Vector3(0,1.5,0)
	e.damping_min=5
	e.damping_max=8
	e.scale_amount_min=size*.4
	e.scale_amount_max=size
	var c=Curve.new()
	c.add_point(Vector2(0,.5))
	c.add_point(Vector2(.3,1))
	c.add_point(Vector2(1,0))
	e.scale_amount_curve=c
	e.emitting=true
	e.finished.connect(e.queue_free)

func suck(from,target,n,color):
	# Pellets hop out and then race to `target`, a callable returning the current goal.
	if pellets.size()>110:return
	for i in n:
		var m=MeshInstance3D.new()
		m.mesh=crumb()
		m.material_override=mat(color,.25)
		m.scale=Vector3.ONE*randf_range(.12,.26)
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		m.position=from+Vector3(randf_range(-.6,.6),randf_range(-.3,.6),randf_range(-.6,.6))
		pellets.append([m,Vector3(randf_range(-5,5),randf_range(3,8),randf_range(-5,5)),-i*.025,target])

func text(p,s,color="ffe27a",size=1.0):
	if texts.size()>24:
		texts[0][0].queue_free()
		texts.remove_at(0)
	var l=Label3D.new()
	add_child(l)
	l.text=s
	l.font=FONT
	l.font_size=72
	l.outline_size=22
	l.pixel_size=.0085*size
	l.modulate=Color(color)
	l.outline_modulate=Color("3a201a")
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test=true
	l.position=p+Vector3(randf_range(-.4,.4),0,randf_range(-.4,.4))
	var cam=get_viewport().get_camera_3d()
	if cam:l.pixel_size*=clampf(cam.global_position.distance_to(l.position)/14,.25,1.0)
	texts.append([l,0.0])

func wave(p,r,color="fff0b0"):
	var m=MeshInstance3D.new()
	var t=TorusMesh.new()
	t.inner_radius=.86
	t.outer_radius=1.0
	t.rings=40
	m.mesh=t
	m.material_override=mat(color,.8)
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.position=p
	m.scale=Vector3.ONE*.2
	var tw=create_tween().set_parallel()
	tw.tween_property(m,"scale",Vector3(r,.4,r),.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m,"scale:y",0.01,.1).set_delay(.34)
	tw.chain().tween_callback(m.queue_free)

func confetti(p):
	for c in ["ff5d5d","ffd84a","5fe0b8","6fb8ff","ff8fd0"]:burst(p,c,22,17,.3,.3)

func _process(dt):
	for i in range(pellets.size()-1,-1,-1):
		var q=pellets[i]
		q[2]+=dt
		if q[2]<.24:
			q[1].y-=22*dt
			q[0].position+=q[1]*dt
			continue
		var goal=q[3].call()
		var d=goal-q[0].position
		var step=dt*(10+(q[2]-.24)*70)
		if d.length()<=step or q[2]>1.6:
			q[0].queue_free()
			pellets.remove_at(i)
			g.sfx.play("pop",goal,randf_range(.9,1.5),-17)
		else:
			q[0].position+=d.normalized()*step
			q[0].scale=q[0].scale.move_toward(Vector3.ONE*.07,dt*.5)
	for i in range(texts.size()-1,-1,-1):
		var q=texts[i]
		q[1]+=dt
		q[0].position.y+=dt*(3.2-2.6*q[1])
		var grow=1.0+.7*maxf(0,1-q[1]*7)
		q[0].scale=Vector3.ONE*grow
		q[0].modulate.a=clampf(2.6-q[1]*2.4,0,1)
		q[0].outline_modulate.a=q[0].modulate.a
		if q[1]>1.05:
			q[0].queue_free()
			texts.remove_at(i)
