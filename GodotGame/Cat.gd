extends Node3D
# Frau Schnurr. The host decides phases and slams, every peer animates them from the shared numbers.
enum {AWAY,WARN,WATCH,LEAVE}
const EDGE=116.0
var g
var bust
var part={}
var paws=[]
var phase=AWAY
var left=130.0
var heading=0.6
var next_slam=0.0
var time=0.0
var rise=0.0
var gaze=Vector3.ZERO
var pending=[]

func _ready():
	bust=g.factory.asset(self,"Cat")
	bust.scale=Vector3.ONE*2.3
	for n in bust.find_children("*","MeshInstance3D",true,false):part[String(n.name).get_slice("_",0)]=n
	bust.position.y=-80

func state():
	return [phase,left,heading]

func apply(v):
	if v[0]!=phase:enter(v[0])
	left=v[1]
	heading=v[2]

func enter(p):
	phase=p
	if p==WARN:
		g.sfx.play("bell",null,1.0,-7)
		g.sfx.play("meow",null,.62,-9)
		g.say("Die Katze kommt! Versteckt euch im Käse oder im Bau!","ff6a55")
	if p==WATCH:g.sfx.play("meow",null,.45,-4)
	if p==LEAVE:g.say("Puh, sie ist weg. Weiterknabbern!","8ee6b2")

func host_tick(dt):
	left-=dt
	match phase:
		AWAY:
			if left<=0:
				heading=randf_range(-2.1,2.1)+PI
				enter(WARN)
				left=6.0+g.s.ups[5]*1.5
		WARN:
			if left<=0:
				enter(WATCH)
				left=13.0
				next_slam=1.3
		WATCH:
			next_slam-=dt
			if next_slam<=0 and left>1.6:
				next_slam=randf_range(1.7,2.6)
				var prey=[]
				for id in g.players:
					if g.seen(id):prey.append(id)
				if not prey.is_empty():
					var u=g.players[prey.pick_random()]
					g.slam.rpc(u.p+Vector3(randf_range(-1,1),0,randf_range(-1,1)))
				elif randf()<.3:
					# Bored cats swat the cheese. Clever mice let her do the digging.
					var a=randf()*TAU
					var from=Vector3(sin(a),0,cos(a))*g.cheese.R*randf_range(.2,.95)
					var top=g.cheese.ray(from+Vector3.UP*(g.cheese.H+2),Vector3.DOWN,g.cheese.H+2)
					g.slam.rpc(top if top!=null else from)
			if left<=0:
				enter(LEAVE)
				left=2.5
		LEAVE:
			if left<=0:
				enter(AWAY)
				left=randf_range(110,170)

func slam_at(p):
	var paw=g.factory.asset(self,"Paw")
	paw.scale=Vector3.ONE*1.1
	var mark=MeshInstance3D.new()
	var disc=CylinderMesh.new()
	disc.top_radius=1
	disc.bottom_radius=1
	disc.height=.06
	mark.mesh=disc
	var m=StandardMaterial3D.new()
	m.albedo_color=Color("d01f1f66")
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mark.material_override=m
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mark)
	mark.position=p+Vector3.UP*.12
	pending.append([paw,mark,p,0.0,false])
	g.sfx.play("whoosh",p,.6,2)

func _process(dt):
	time+=dt
	var goal={AWAY:-80.0,WARN:-30.0+4*sin(time*2),WATCH:13.0,LEAVE:-80.0}[phase]
	rise=lerpf(rise,goal,1-exp(-dt*(1.1 if phase==LEAVE else 2.4)))
	var out=Vector3(sin(heading),0,cos(heading))
	bust.position=out*EDGE+Vector3.UP*(rise+sin(time*1.7)*.6)
	bust.visible=rise>-72
	var want=Vector3.ZERO
	if phase==WATCH:
		var best=1e9
		for id in g.players:
			var u=g.players[id]
			if g.seen(id) and u.p.distance_to(bust.position)<best:
				best=u.p.distance_to(bust.position)
				want=u.p
		if best>1e8:want=Vector3(sin(time*.9)*45,0,cos(time*.7)*45)
	gaze=gaze.lerp(want,1-exp(-dt*4))
	var d=gaze-bust.position
	bust.rotation.y=atan2(d.x,d.z)
	var alert=phase==WATCH
	for k in ["L","R"]:
		part["Pupil"+k].rotation=Vector3(.22+.05*sin(time*3),.12*sin(time*2.3),0)
		part["Pupil"+k].scale.x=1.9+.4*sin(time*4) if alert else 1.0
		part["Ear"+k].rotation.z=(1 if k=="L" else -1)*(.16*maxf(0,sin(time*2.7+(0.0 if k=="L" else 2.0)))-.05)
		part["Eye"+k].scale.y=clampf(absf(fmod(time,3.7)-.12)*12,.06,1)
		part["Pupil"+k].scale.y=part["Eye"+k].scale.y
	part["Jaw"].rotation.x=.22+.16*sin(time*6) if alert else .03
	for i in range(pending.size()-1,-1,-1):
		var q=pending[i]
		q[3]+=dt
		var t=q[3]
		var lift=0.0
		if t<1.0:lift=46-6*sin(t*PI)
		elif t<1.12:lift=46*(1-(t-1.0)/.12)
		elif t>1.7:lift=(t-1.7)*70
		q[1].scale=Vector3(1,1,1)*lerpf(.5,5.0,clampf(t,0,1))
		q[1].visible=t<1.15
		q[0].position=q[2]+Vector3.UP*lift
		q[0].rotation=Vector3.ZERO
		q[0].rotate_y(atan2(-out.x,-out.z))
		q[0].rotate(Vector3(out.z,0,-out.x).normalized(),.3)
		if t>=1.12 and not q[4]:
			q[4]=true
			g.slam_landed(q[2])
		if t>2.5:
			q[0].queue_free()
			q[1].queue_free()
			pending.remove_at(i)
