extends Node3D
# The local mouse: movement, climbing, tumbling, digging input, camera and first-person paws.
const WALK=10.5
const GRAVITY=27.0
var g
var body=CharacterBody3D.new()
var capsule=CapsuleShape3D.new()
var form=CollisionShape3D.new()
var cam=Camera3D.new()
var yaw=0.0
var pitch=-.05
var facing=PI
var vel=Vector3.ZERO
var stamina=1.0
var tumble=0.0
var dance=false
var third=false
var climbing=false
var moving=false
var biting=false
var sprint=false
var coyote=0.0
var wish_jump=0.0
var bite_wait=0.0
var special_wait=0.0
var swing=9.0
var shake=0.0
var kick=Vector2.ZERO
var walk_time=0.0
var held
var held_id=-1
var teeth
var zoom=6.0
var safe=Vector3(0,.1,56)
var stuck=0.0
var blocked=0.0
var lamp=OmniLight3D.new()
var fall_from=0.0

func _ready():
	add_child(body)
	body.collision_layer=4
	body.collision_mask=1
	body.floor_max_angle=deg_to_rad(56)
	body.floor_snap_length=.5
	capsule.radius=.5
	capsule.height=1.75
	form.shape=capsule
	form.position.y=.875
	body.add_child(form)
	add_child(cam)
	cam.fov=74
	cam.near=.06
	cam.far=900
	add_child(lamp)
	lamp.light_color=Color("ffdca0")
	lamp.omni_range=15
	lamp.shadow_enabled=false
	teeth=Node3D.new()
	cam.add_child(teeth)
	for k in [-1,1]:
		for row in [-1,1]:
			var b=g.factory.box(teeth,"fffdf5",k*.075,row*.42,-.46,.14,.24,.05)
			b.name="T%d%d"%[row,k]
			b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func pos():
	return body.position

func place(p,look=0.0):
	body.position=p
	body.velocity=Vector3.ZERO
	vel=Vector3.ZERO
	yaw=look
	facing=look+PI
	pitch=-.05
	tumble=0
	fall_from=p.y

func fling(v,time=1.5):
	if tumble<=0:shake=maxf(shake,.8)
	vel=v
	tumble=time
	dance=false
	coyote=0
	g.sfx.play("squeak",pos(),.8,0)

func key(k):
	return Input.is_physical_key_pressed(k)

func can_act():
	return g.playing and not g.shop.open and tumble<=0

func eye():
	return pos()+Vector3.UP*1.5

func aim_dir():
	return -(Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)).z

func outside_view():
	return third or tumble>0 or dance or g.lifted_by(g.me()) or g.tool>=7

func _physics_process(dt):
	if not g.playing:return
	var wish=Vector3.ZERO
	var riding=g.tool>=7
	var free=can_act()
	var bot=g.autopilot
	if bot:wish=bot.wish
	elif free:
		wish=Vector3(int(key(KEY_D))-int(key(KEY_A)),0,int(key(KEY_S))-int(key(KEY_W))).normalized().rotated(Vector3.UP,yaw)
	moving=wish.length()>.1
	if moving:dance=false
	sprint=free and moving and key(KEY_SHIFT) and stamina>.02 and not riding
	var carrier=g.lifted_by(g.me())
	if carrier:
		var u=g.players.get(carrier)
		if u:
			body.position=body.position.lerp(u.p+Vector3.UP*2.25,1-exp(-dt*22))
			vel=Vector3.ZERO
		if wish_jump>0:g.ask("wriggle",[])
		wish_jump=0
		return
	var top=WALK*(1+.09*g.s.ups[1])*(1.5 if sprint else 1.0)*(1.85 if riding else 1.0)*g.burden()
	var floor_now=body.is_on_floor()
	var flat=Vector3(vel.x,0,vel.z)
	var grip=((3.5 if floor_now else .12) if tumble>0 else (13.0 if floor_now else 4.5))
	flat=flat.lerp(wish*top,1-exp(-dt*grip))
	vel.x=flat.x
	vel.z=flat.z
	vel.y-=GRAVITY*dt
	if floor_now:
		coyote=.12
		if tumble<=0:vel.y=maxf(vel.y,-2.0)
	else:coyote-=dt
	wish_jump-=dt
	if wish_jump>0 and coyote>0 and tumble<=0:
		vel.y=11.4
		coyote=0
		wish_jump=0
		g.sfx.play("jump",pos(),randf_range(.95,1.15),-10)
	# Hold jump against a wall to scramble up the cheese.
	climbing=false
	var holds=key(KEY_SPACE) if not bot else bot.climb
	if holds and body.is_on_wall() and moving and stamina>0 and tumble<=0 and not riding:
		var n=body.get_wall_normal()
		if wish.dot(n)<-.25:
			climbing=true
			vel.y=maxf(vel.y,6.2+g.s.ups[4]*.35)
			stamina-=dt*(.36/(1+g.s.ups[4]*.45))
	if sprint:stamina-=dt*(.2/(1+g.s.ups[4]*.45))
	elif not climbing:stamina=minf(1,stamina+dt*(.42 if floor_now else .12))
	stamina=maxf(0,stamina)
	var before=vel
	var start=body.position
	body.velocity=vel
	body.move_and_slide()
	vel=body.velocity
	var gained=Vector2(body.position.x-start.x,body.position.z-start.z).length()
	blocked=blocked+dt if moving and gained<top*dt*.3 else 0.0
	if tumble>0:
		tumble-=dt
		for i in body.get_slide_collision_count():
			var n=body.get_slide_collision(i).get_normal()
			if before.dot(n)<-5:
				vel=before.bounce(n)*.55
				g.sfx.play("boing",pos(),randf_range(.8,1.2),-7)
				g.fx.puff(pos()+Vector3.UP*.4)
				break
	elif body.is_on_floor():
		if not floor_now and before.y<-15:
			shake=maxf(shake,.25)
			g.fx.puff(pos())
			g.sfx.play("thud",pos(),1.2,-10)
	var p=pos()
	# Toys on the table
	if p.distance_to(g.pantry.CUSHION+Vector3.UP*2.7)<3.2 and p.y>2.2 and before.y<=0 and floor_now:
		vel.y=21
		g.sfx.play("boing",p,1.0,0)
		g.fx.puff(p)
	if Vector2(p.x-g.TRAP.x,p.z-g.TRAP.z).length()<2.1 and p.y<1.6 and floor_now and tumble<=0:g.launch()
	if body.is_on_floor() and Vector2(p.x,p.z).length()<98:safe=p
	if p.y<-16:
		place(g.SPAWN+Vector3(randf_range(-3,3),6,0))
		g.say("Vom Tisch gefallen!","ffb36b")
		g.ask("fell",[])
	# Freed only if a mouse is genuinely wedged inside solid cheese.
	if g.cheese.solid(p+Vector3.UP*.9):
		stuck+=dt
		if stuck>1.0:
			body.position.y+=dt*14
	else:stuck=0
	if moving:walk_time+=dt*(1.5 if sprint else 1.0)
	dig(dt,free or bot!=null)

func squeeze(flat,r):
	# Nibbles the space right in front of the body if cheese is what blocks the way.
	if g.cheese.ray(pos()+Vector3.UP*.5,Vector3.UP,2.2)==null and g.cheese.ray(pos()+Vector3.UP*.7,flat,1.8)==null:return false
	var ahead=pos()+flat*(.55+randf()*.6)+Vector3.UP*(1.0+randf()*.5)
	g.bite_feedback(ahead,r,false)
	g.ask("dig",[ahead,false])
	return true

func dig(dt,free):
	bite_wait-=dt
	special_wait-=dt
	swing+=dt
	biting=false
	if not free or g.at_home(pos()):return
	var bot=g.autopilot
	var captured=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	var left=(captured and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)) or (bot and bot.bite)
	var heavy=captured and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if g.carrying(g.me())!=null:
		# Full paws must never trap a mouse in its own tunnel: it munches its way forward.
		if blocked>.3 and bite_wait<=0:
			var d=aim_dir()
			bite_wait=maxf(.35,g.TOOLS[g.tool][2])
			squeeze(Vector3(d.x,0,d.z).normalized(),g.TOOLS[g.tool][1])
		return
	if g.throw_lock>0:return
	if not left and not heavy:return
	dance=false
	biting=left
	var big=heavy and special_wait<=0
	if bite_wait>0 and not big:return
	if not left and not big:return
	var t=g.TOOLS[g.tool]
	bite_wait=t[2]
	swing=0
	g.rig_hit(g.me())
	var dir=aim_dir()
	var hit=g.cheese.ray(eye()-dir*.2,dir,7.5 if g.tool>=7 else 5.0)
	if blocked>.2 and dir.y<.6:
		# Wedged against a lip or ceiling.
		if squeeze(Vector3(dir.x,0,dir.z).normalized(),t[1]):return
	if hit==null:
		g.sfx.play("whoosh",null,randf_range(1.2,1.6),-20)
		return
	if big:
		special_wait=g.special_time()
		shake=maxf(shake,.55)
		g.fx.wave(hit,4)
	shake=maxf(shake,.1+t[1]*.035)
	kick.y+=.012*t[1]
	kick.x+=randf_range(-.008,.008)*t[1]
	g.bite_feedback(hit,t[1],big)
	var center=hit+dir*t[1]*.3
	# While walking into the cheese a bite is centred on the body, so tunnels end up walkable.
	if moving and absf(dir.y)<.5:center.y=lerpf(center.y,pos().y+maxf(.9,t[1]*.62),.7)
	g.ask("dig",[center,big])

func _process(dt):
	if not g.playing:return
	if absf(pitch)<9 and biting or climbing:facing=yaw+PI
	elif moving and outside_view() or moving:
		var v=Vector3(vel.x,0,vel.z)
		if outside_view() and v.length()>1:facing=lerp_angle(facing,atan2(v.x,v.z),1-exp(-dt*14))
		else:facing=yaw+PI
	elif not outside_view():facing=yaw+PI
	camera(dt)

func camera(dt):
	shake=maxf(0,shake-dt*1.9)
	kick=kick.lerp(Vector2.ZERO,1-exp(-dt*13))
	var s=shake*shake
	var j=Vector2(randf_range(-1,1),randf_range(-1,1))*s*.12
	var turned=Basis(Vector3.UP,yaw+kick.x+j.x)*Basis(Vector3.RIGHT,clampf(pitch+kick.y+j.y,-1.5,1.5))
	var out=outside_view()
	var riding=g.tool>=7
	cam.global_basis=turned
	var target_fov=74.0+(8 if sprint else 0)+(6 if riding and moving else 0)
	cam.fov=lerpf(cam.fov,target_fov,1-exp(-dt*7))
	var bob=sin(walk_time*13)*.07 if moving and body.is_on_floor() else 0.0
	if out:
		var focus=pos()+Vector3.UP*(2.9 if riding else 1.9)
		var reach=8.5 if riding or tumble>0 or dance else 5.4
		var back=turned.z
		var d=0.0
		while d<reach:
			var q=focus+back*(d+.7)
			if g.cheese.solid(q) or q.y<.35 and absf(q.x)<TABLE_SAFE and absf(q.z)<TABLE_SAFE:break
			d+=.3
		zoom=minf(lerpf(zoom,d,1-exp(-dt*9)),d)
		cam.position=focus+back*zoom
	else:
		cam.position=eye()+Vector3.UP*bob+turned.x*sin(walk_time*6.5)*.03
	lamp.position=eye()+Vector3.UP*.5-turned.z*-.8
	var dark=1.0 if g.cheese.covered(pos()) else 0.0
	lamp.light_energy=lerpf(lamp.light_energy,1.7*dark,1-exp(-dt*4))
	lamp.visible=lamp.light_energy>.03
	first_person(dt,not out)

const TABLE_SAFE=200.0

func first_person(_dt,shown):
	var i=g.tool
	if held_id!=i:
		if held:held.queue_free()
		held_id=i
		held=g.factory.asset(cam,"Hand")
		if i>0 and i<7:
			var t=g.factory.asset(held,"Tool"+str(i))
			t.rotation=Vector3(-.12,[0.0,1.47,1.38,-1.23,2.52,-1.21,.6][i],.26)
		for m in held.find_children("*","MeshInstance3D",true,false):m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var load_item=g.carrying(g.me())!=null
	held.visible=shown and not load_item and i>0
	held.scale=Vector3.ONE*.36
	var k=clampf(swing/.32,0,1)
	var chop=sin(k*PI)*(1-k*.4) if swing<.32 else 0.0
	var sway=Vector2(sin(walk_time*6.5)*.025,absf(cos(walk_time*6.5))*.03) if moving else Vector2(0,sin(g.clock*2)*.006)
	if i in [4,5,6]:
		var buzz=.012 if biting else 0.0
		held.position=Vector3(.5+sway.x+randf_range(-buzz,buzz),-.38-sway.y+randf_range(-buzz,buzz),-.8-chop*.1)
		held.rotation=Vector3(-.75-chop*.25,.1,0)
	else:
		held.position=Vector3(.52-chop*.2+sway.x,-.36-sway.y+chop*.1,-.79-chop*.2)
		held.rotation=Vector3(-.1-chop*1.45,chop*.35,chop*.25)
	teeth.visible=shown and i==0 and not load_item and swing<.3
	if teeth.visible:
		var c=sin(clampf(swing/.3,0,1)*PI)
		for n in teeth.get_children():n.position.y=signf(n.position.y)*(.5-.31*c)

func _unhandled_input(e):
	if not g.playing or g.shop.open:return
	if e is InputEventMouseButton and e.pressed:
		if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			g.throw_lock=.25
			return
		if e.button_index==MOUSE_BUTTON_LEFT and tumble<=0 and g.carrying(g.me())!=null:
			g.ask("toss",[aim_dir()*19+Vector3.UP*4.5+Vector3(vel.x,0,vel.z)*.5])
			g.throw_lock=.4
			swing=0
			g.rig_hit(g.me())
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:g.cycle(-1)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:g.cycle(1)
	if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw=wrapf(yaw-e.relative.x*.0026*g.opts.sens,-PI,PI)
		pitch=clampf(pitch-e.relative.y*.0026*g.opts.sens,-1.45,1.45)
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_SPACE:wish_jump=.13
			KEY_V:third=not third
			KEY_C:
				if tumble<=0:dance=not dance
			KEY_Q:g.ask("piep",[randi()%g.PIEPS.size()])
			KEY_X:g.toggle_ride()
			KEY_R:g.sniff()
			KEY_F:
				if can_act():
					swing=0
					g.ask("smack",[aim_dir()])
			KEY_E:
				if can_act() or g.lifted_by(g.me()):g.interact()
		if e.physical_keycode>=KEY_1 and e.physical_keycode<=KEY_7:g.choose_tool(e.physical_keycode-KEY_1)
