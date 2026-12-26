extends RefCounted
# Procedural animation for one mouse. bind() turns the flat Blender parts into a small skeleton,
# update() blends gaits, digging, carrying, climbing, dancing and tumbling, plus googly pupils.
var root
var hip=Node3D.new()
var head=Node3D.new()
var part={}
var rest={}
var tail=[]
var phase=0.0
var time=randf()*9.0
var squash=0.0
var squash_v=0.0
var look=Vector2.ZERO
var look_v=Vector2.ZERO
var last_pos=Vector3.ZERO
var last_vel=Vector3.ZERO
var last_yaw=0.0
var whip=0.0
var blink=2.0
var was_grounded=true
var step_cb=null
var foot_side=1.0
var swing=9.0
var blend={}

func bind(mouse):
	root=mouse
	mouse.add_child(hip)
	hip.add_child(head)
	head.position=Vector3(0,1.36,0)
	for node in mouse.find_children("*","MeshInstance3D",true,false):
		var key=String(node.name).get_slice("_",0)
		part[key]=node
		var at=node.position
		node.get_parent().remove_child(node)
		node.owner=null
		if key.begins_with("Hull") or key.begins_with("Foot") or key.begins_with("Paw") or key.begins_with("Tail"):
			hip.add_child(node)
			node.position=at
		else:
			head.add_child(node)
			node.position=at-head.position
		rest[key]=node.position
	for i in 6:
		var n=part["Tail%d"%i]
		tail.append(n)
		if i:
			n.reparent(tail[i-1],false)
			n.position=Vector3(0,0,-.21)

func anchor(key):
	return {"head":head,"hip":hip,"paw":part["PawR"]}[key]

func ease_to(key,goal,dt,rate=12.0):
	blend[key]=lerpf(blend.get(key,goal),goal,1-exp(-dt*rate))
	return blend[key]

func hit():
	swing=0.0

func bump(v):
	squash_v+=v

# s: speed, grounded, biting, climbing, tumble, dance, carry, driving, holding, pitch, cower
func update(dt,s,pos,yaw):
	dt=clampf(dt,.0001,.05)
	time+=dt
	swing+=dt
	var vel=(pos-last_pos)/dt
	if vel.length()>60:vel=Vector3.ZERO
	var acc=(vel-last_vel).limit_length(9)
	last_pos=pos
	last_vel=last_vel.lerp(vel,.5)
	var turn=wrapf(yaw-last_yaw,-PI,PI)/dt
	last_yaw=yaw
	var walk=clampf(s.speed/8.0,0,1.8) if s.grounded and not s.driving else 0.0
	phase+=dt*(5.5+walk*8.5)
	var stride=ease_to("walk",minf(walk,1.25),dt,14)
	var swingx=sin(phase)*stride
	# Landing and take-off squash.
	if s.grounded and not was_grounded:squash_v-=clampf(-last_vel.y*.35,1.5,7)
	if not s.grounded and was_grounded:squash_v+=3
	was_grounded=s.grounded
	squash_v+=(-squash*170-squash_v*13)*dt
	squash=clampf(squash+squash_v*dt,-.38,.38)
	var breathe=sin(time*2.6)*.012
	hip.scale=Vector3(1-squash*.55,1+squash+breathe,1-squash*.55)
	var bob=absf(cos(phase))*.17*stride
	var lean=clampf(stride*.13,0,.24)
	var hop=0.0
	var hipy=0.0
	var roll=-swingx*.07
	var headrot=Vector3(clampf(-s.pitch*.55,-.5,.5),0,0)
	var paw_l=Vector3(-swingx*.95,0,-.12-stride*.1)
	var paw_r=Vector3(swingx*.95,0,.12+stride*.1)
	var foot_l=Vector3(maxf(0,cos(phase))*.3,0,swingx*.5)*stride
	var foot_r=Vector3(maxf(0,-cos(phase))*.3,0,-swingx*.5)*stride
	var brow=0.0
	var ear=0.0
	var gape=0.0
	if not s.grounded and not s.driving:
		var up=clampf(last_vel.y*.09,-1,1)
		paw_l=Vector3(-1.1-up*.7,0,-.75)
		paw_r=Vector3(-1.1-up*.7,0,.75)
		foot_l=Vector3(.1+.1*up,0,.18)
		foot_r=Vector3(.02,0,-.2)
		lean+=.1
	if s.holding:paw_r=Vector3(-.75+swingx*.18,0,.1)
	if s.biting:
		brow=1.0
		if s.holding:
			# Wind-up, snap and follow-through driven by the actual bite.
			var k=swing/.3
			paw_r.x=-2.35+2.2*smoothstep(0,.35,k)-1.5*smoothstep(.4,1,k)
			lean+=.24*exp(-k*2.2)
			paw_l=Vector3(-.8,0,-.2)
		else:
			var chew=sin(time*31)
			lean+=.2+.09*chew
			headrot.x+=.2+.15*chew
			paw_l=Vector3(-1.45+.25*sin(time*27),0,.32)
			paw_r=Vector3(-1.45-.25*sin(time*27),0,-.32)
			gape=.06*absf(chew)
	if s.climbing:
		paw_l=Vector3(-2.5+.7*sin(time*13),0,-.2)
		paw_r=Vector3(-2.5-.7*sin(time*13),0,.2)
		foot_l=Vector3(.18+.16*sin(time*13+PI),0,.2)
		foot_r=Vector3(.18+.16*sin(time*13),0,.2)
		roll=.09*sin(time*13)
		headrot.x=-.35
	if s.carry:
		paw_l=Vector3(-2.75+.05*sin(phase*2),0,.1)
		paw_r=Vector3(-2.75-.05*sin(phase*2),0,-.1)
		brow=maxf(brow,.5)
	if s.driving:
		paw_l=Vector3(-1.25+turn*.08,0,.1)
		paw_r=Vector3(-1.25-turn*.08,0,-.1)
		foot_l=Vector3(.1,0,.35)
		foot_r=foot_l
		roll=clampf(turn*.05,-.2,.2)
	if s.dance:
		var b=time*8.0
		var move=int(time/2.4)%3
		hop=absf(sin(b))*.32
		roll=.24*sin(b)
		headrot=Vector3(.1*sin(b*2),.3*sin(b*.5),.2*sin(b))
		if move==0:
			paw_l=Vector3(-2.7,0,-.4+.5*sin(b))
			paw_r=Vector3(-2.7,0,.4+.5*sin(b))
		elif move==1:
			paw_l=Vector3(-1.4+sin(b),0,-.8)
			paw_r=Vector3(-1.4-sin(b),0,.8)
			hipy=.6*sin(b*.5)
		else:
			paw_l=Vector3(-.4,0,-1.5-.4*sin(b*2))
			paw_r=Vector3(-.4,0,1.5+.4*sin(b*2))
			hipy=fmod(b*.8,TAU)
		foot_l=Vector3(maxf(0,sin(b))*.4,0,0)
		foot_r=Vector3(maxf(0,-sin(b))*.4,0,0)
	if s.cower and not s.dance and s.speed<1 and not s.biting:
		paw_l=Vector3(-2.2,0,.55)
		paw_r=Vector3(-2.2,0,-.55)
		headrot=Vector3(.3,.05*sin(time*50),0)
		hop=-.05
		brow=-1.0
		ear=.7
	if s.tumble:
		paw_l=Vector3(sin(time*21)*1.6-1.2,0,-1.1)
		paw_r=Vector3(cos(time*19)*1.6-1.2,0,1.1)
		foot_l=Vector3(.2*sin(time*23)+.2,0,.3*cos(time*18))
		foot_r=Vector3(.2*cos(time*22)+.2,0,.3*sin(time*20))
		brow=-1.0
		gape=.05
	var q=1-exp(-dt*22)
	hip.position.y=lerpf(hip.position.y,bob+hop,q)
	hip.rotation.x=ease_to("lean",lean,dt)
	hip.rotation.z=lerpf(hip.rotation.z,roll,q)
	hip.rotation.y=hipy
	head.rotation=head.rotation.lerp(headrot+Vector3(-lean*.7,clampf(turn*.045,-.4,.4),-roll*.8),q)
	head.position.y=1.36+.03*sin(phase*2)*stride
	part["PawL"].rotation=part["PawL"].rotation.lerp(paw_l,1-exp(-dt*34))
	part["PawR"].rotation=part["PawR"].rotation.lerp(paw_r,1-exp(-dt*34))
	part["FootL"].position=part["FootL"].position.lerp(rest["FootL"]+Vector3(0,foot_l.x,foot_l.z),q)
	part["FootR"].position=part["FootR"].position.lerp(rest["FootR"]+Vector3(0,foot_r.x,foot_r.z),q)
	part["FootL"].rotation.x=foot_l.x*1.3-foot_l.z*.4
	part["FootR"].rotation.x=foot_r.x*1.3-foot_r.z*.4
	if stride>.2 and signf(sin(phase))!=foot_side:
		foot_side=signf(sin(phase))
		if step_cb:step_cb.call()
	# Ears trail behind, tail whips around.
	var drag=clampf(-last_vel.y*.05-stride*.18,-.55,.55)
	for k in ["L","R"]:
		var side=-1.0 if k=="L" else 1.0
		part["Ear"+k].rotation=Vector3(drag+.05*sin(time*2+side),0,side*(-.08*sin(phase*2)*stride-ear))
		part["Brow"+k].position=rest["Brow"+k]+Vector3(0,-.07*maxf(brow,0)+.08*maxf(-brow,0),0)
		part["Brow"+k].rotation.z=side*(.35*maxf(brow,0)-.35*maxf(-brow,0))
		part["Tooth"+k].position.y=rest["Tooth"+k].y-gape
	whip=lerpf(whip,clampf(-turn*.09,-.6,.6),1-exp(-dt*7))
	for i in 6:
		tail[i].rotation=Vector3(.24-.1*i+drag*.4+(.1*sin(phase*2-i) if stride>.1 else 0.0),whip+sin(time*(3.0+stride*5)-i*.75)*(.17+.1*stride),0)
	# Googly pupils: a damped pendulum shaken by acceleration.
	var local=acc.rotated(Vector3.UP,-yaw)
	look_v+=(Vector2(-local.x,-local.y)*.9-look*95-look_v*5.5)*dt*1.0
	if s.tumble:look_v+=Vector2(sin(time*37),cos(time*31))*dt*70
	look+=look_v*dt
	if look.length()>.5:
		look=look.limit_length(.5)
		look_v*=-.35
	blink-=dt
	if blink<-.13:blink=randf_range(1.5,5.0)
	var lid=clampf(absf(blink+.065)/.065,.08,1) if blink<0 else 1.0
	if s.tumble or s.cower:lid=1.18
	for k in ["L","R"]:
		part["Eye"+k].scale.y=lid
		part["Pupil"+k].scale=Vector3.ONE*(.62 if s.cower or s.tumble else 1.0)*Vector3(1,lid,1)
		part["Pupil"+k].rotation=Vector3(-look.y,look.x*(1.0 if k=="L" else .8),0)
