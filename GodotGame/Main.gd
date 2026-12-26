extends Node3D

const PORT = 27844
const MACHINES = ["Klappergebiss","Reiben-Rover","Fondue-UFO","Gouda-Laser","Mondbohrer","Mahlmobil","Butterstampfer","Saugschnecke","Gabelblitz","Kernschmelzer"]
const Terrain=preload("res://Moon.gd")
const BASE=Terrain.HUB
var moon=Terrain.new()
var visor=preload("res://Visor.gd").new()
var pitch=-0.033
var eyes=false
var held_mesh
var held_id=-1
var cargo={}
var depleted=0
var ore_timer={}
var walk_time=0.0
const TOOLS=["Zähne","Spitzhacke","Plüschhammer","Käsereibe","Wirbelbohrer","Kreissäge","Sternengabel","Bohrkart","Butterquirl","Krümelsauger","Dreizack-Trike","Plasmamobil"]
const LEVEL=[0,0,1,3,6,10,16,2,12,25,45,70]
const FIND=[0,0,1,2,4,7,10,2,8,15,24,36]
const POWER=[1.0,1.35,1.55,1.78,2.1,2.5,3.0,1.8,2.65,3.5,4.4,5.5]
const Atlas=preload("res://Atlas.gd")
var atlas=Atlas.new()
var factory=preload("res://Factory.gd").new()
var caches=[]
var tool=0
var axes={}
var knock=Vector3.ZERO
var cooldown={}
var gesture={}
var message_time=0.0
var description
var unlock
var state=fresh()
var limbs={}
var rank_by_id={}
var action_times={}
var charge={}
var race_time=0
var race_stage=0
var race_angles=0.0
var ring
var race_label
var action_hud
const POWERS=["Nagerwut","Rindenspalter","Wumm!","Parmesanregen","Tiefenstoß","Sägefieber","Sternenregen","Vollgas","Quirlsturm","Saugschub","Dreifachstoß","Supernova"]
const SKINS=["Gouda-Gigant","Cheddar-Klippe","Emmentaler","Parmesankern","Mondkäse"]
const COLORS=["ffffff","ffad67","fff8a4","ffce97","affff9"]
var zone=-1
var rind=[]
var game_time=0
var result=false
var particles=[]
var cached_tree=-1
var chosen=0
var previous_finds=-1

func fresh():
	var tree=PackedByteArray()
	tree.resize(1200)
	return [0,45.0,0.0,[0,0,0,0,0,0,0,0,0,0],[0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0],tree,1,0,0,0,0]

var players = {}
var models = {}
var bots = []
var pos = Vector3(6,0,62)
var yaw = 0.0
var angle = PI
var clock = 0.0
var timer = 0.0
var tick = 0
var gold = 0
var speed = 0.0
var online = false
var guest = false
var linked = true
var ping = 0.0

var music
var crunch
var ui = CanvasLayer.new()
var menu = Panel.new()
var page = -1
var bench
var tip
var address
var notice = ""
var muted = false
var path = "user://kaese.save"

func model(key):
	var node = load("res://"+key+".glb").instantiate()
	add_child(node)
	return node

func audio(file,volume):
	var a = AudioStreamPlayer.new()
	a.stream = load("res://"+file+".mp3")
	a.volume_db = volume
	add_child(a)
	return a

func _ready():
	get_tree().auto_accept_quit=false
	for part in $Cheese.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var mat=part.get_active_material(i)
			if mat and mat.albedo_texture:
				mat.texture_repeat=true
				rind.append(mat)
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("92dcff")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff7f2")
	env.ambient_light_energy = 0.65
	$Camera.environment = env
	add_child(moon)
	moon.build(env)
	$Camera.fov=65
	$Camera.far=950
	$Sun.shadow_enabled=true
	$Sun.directional_shadow_max_distance=108
	$Sun.rotation_degrees=Vector3(-32,-42,0)
	$Sun.light_energy=1.16
	$Sun.light_color=Color("fff3dc")
	for i in 5:
		bots.append(model("Bot"+str(i)))
	for i in 5:
		var frame=Node3D.new()
		add_child(frame)
		factory.vehicle(frame,i)
		frame.scale=Vector3.ONE*0.68
		bots.append(frame)
	ring=factory.pivot(self)
	for j in 18:
		factory.ball(ring,"ffbf22" if j%2 else "fffbd8",1.58*sin(TAU*j/18),1.58*cos(TAU*j/18),0,0.24)
	race_label=factory.signboard(ring,"",0,2.4,0,0.009)
	for i in 3:caches.append(factory.cache(self,i))
	atlas.game=self
	music = audio("0",-14)
	music.stream.loop = true
	if DisplayServer.get_name()!="headless": music.play()
	crunch = audio("1",-12)
	build_ui()
	multiplayer.server_relay=false
	multiplayer.connected_to_server.connect(connected)
	multiplayer.connection_failed.connect(leave)
	multiplayer.server_disconnected.connect(leave)
	multiplayer.peer_disconnected.connect(drop_player)
	if FileAccess.file_exists(path):
		var data = FileAccess.open(path,FileAccess.READ).get_var()
		if data is Array:
			if data.size()==11:state=data
			elif data.size()==5:
				state[0]=data[0]
				state[1]=data[1]
				state[2]=data[2]
				for i in 5:state[3][i]=data[3][i]
	tool=1 if state[6]&2 else 0
	if "--host" in OS.get_cmdline_user_args(): host()
	if "--join" in OS.get_cmdline_user_args(): join_game()

func drop_player(id):
	players.erase(id)
	cargo.erase(id)
	charge.erase(id)
	action_times.erase(id)
	cooldown.erase(id)
	gesture.erase(id)

func save():
	if not guest:
		var file = FileAccess.open(path,FileAccess.WRITE)
		if file: file.store_var(state)

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		music.stop()
		crunch.stop()
		set_process(false)
		await get_tree().create_timer(0.25).timeout
		get_tree().quit()

func _exit_tree():
	if online:multiplayer.multiplayer_peer.close()
	music.stop()
	crunch.stop()
	save()

func host():
	if online: return
	var peer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT,7)!=OK:
		say("Port belegt")
		return
	multiplayer.multiplayer_peer = peer
	online = true
	print("Host bereit")
	show_menu(-1)

func join_game():
	if online: return
	var peer = ENetMultiplayerPeer.new()
	if peer.create_client(address.text.strip_edges(),PORT)!=OK:
		say("Ungültige Adresse")
		return
	save()
	players.clear()
	guest = true
	linked = false
	online = true
	multiplayer.multiplayer_peer = peer
	show_menu(-1)

func connected():
	pos.x+=1.85*(1+multiplayer.get_unique_id()%7)
	linked = true
	print("Verbunden")

func leave():
	if not online:return
	online=false
	multiplayer.multiplayer_peer.close()
	save()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	get_tree().reload_current_scene.call_deferred()

func radius():
	return 25*pow(1-state[0]/100.0,1.0/3)

func hp(n):
	return round((45+min(n,10)*71+n*n*3.65)*pow(1.21,n))

func machine_level(i):
	return i*20 if i<5 else 5+20*(i-5)

func price(i):
	return ceil(25*pow(1.21,machine_level(i)+state[3][i]*2))

func tool_price(i):
	return ceil((12+33*(i-1))*pow(1.21,LEVEL[i]))

func points():
	return 4+state[0]*6+state[7]-state[5].count(1)

func at_base(where):
	return where.distance_to(BASE)<=7.9

func available(kind,i):
	match kind:
		0,6:return i>=0 and i<10 and state[0]>=machine_level(i) and state[2]>=price(i)
		1:return i>=0 and i<1200 and points()>0 and not state[5][i] and atlas.reachable(i)
		3:return i>0 and i<12 and not state[6]&(1<<i) and state[0]>=LEVEL[i] and state[7]>=FIND[i] and state[2]>=tool_price(i)
		4:return state[5].count(1)>0
		5:return i>=0 and i<1200 and not state[5][i] and atlas.path_to(i).size()<=points()
	return false

@rpc("any_peer","reliable")
func buy(kind:int,i:int):
	var id=multiplayer.get_remote_sender_id()
	if not id:id=1
	if (kind==4 and id!=1) or guest or state[0]>=100 or not players.has(id) or not at_base(players[id][0]) or not available(kind,i):return
	match kind:
		0,6:
			while state[2]>=price(i):
				state[2]-=price(i)
				state[3][i]+=1
				if kind==0:break
		1,5:
			for node in (atlas.path_to(i) if kind==5 else [i]):
				state[5][node]=1
				var branch=int(node/100)
				state[4][branch]+=0.18 if node%10 in [3,6,9] else 0.1
		3:
			state[2]-=tool_price(i)
			state[6]|=1<<i
			if id==1:tool=i
			else:equip.rpc_id(id,i)
		4:
			state[5].fill(0)
			state[4].fill(0.0)
	save()

@rpc("authority","reliable")
func equip(i):
	chosen=i

func cycle():
	for j in 12:
		tool=(tool+1)%12
		if state[6]&(1<<tool):break

func say(msg):
	notice=msg
	message_time=2.3

func pocket(i):
	var a=0.185+state[0]*1.7+i*TAU/3
	return Vector3(sin(a),0,cos(a))*radius()

func target(p):
	for i in 3:
		if not state[8]&(1<<i) and pocket(i).distance_to(p)<3.7:return i
	return -1

@rpc("any_peer","reliable")
func smack(hard:bool):
	if guest:return
	var id=multiplayer.get_remote_sender_id()
	if not id:id=1
	if players.has(id) and at_base(players[id][0]):return
	if not players.has(id) or cooldown.get(id,0)>tick:return
	cooldown[id]=tick+(13 if hard else 7)
	var p=players[id][0]
	var hit=0
	var best=4.2
	for key in players:
		var d=p.distance_to(players[key][0])
		if key!=id and d<best and not at_base(players[key][0]):
			best=d
			hit=key
	var impulse=Vector3.ZERO
	if hit:
		impulse=(players[hit][0]-p).normalized()
		if impulse.length()<0.1:impulse=Vector3.RIGHT
		impulse*=34 if hard else 19
	impact(id,hit,impulse,hard)
	if online:impact.rpc(id,hit,impulse,hard)

@rpc("authority","reliable")
func impact(id,hit,impulse,hard):
	gesture[id]=[clock,hard]
	if hit==multiplayer.get_unique_id():
		knock=impulse
		ping=0.36
	if hit and players.has(hit):
		burst(players[hit][0]+Vector3.UP*2,"ff746e",10)
	if id==multiplayer.get_unique_id() or hit==multiplayer.get_unique_id():
		crunch.pitch_scale=0.65 if hard else 1.65
		if DisplayServer.get_name()!="headless":crunch.play()

func burst(p,c,n):
	for j in n:
		var m=factory.box(self,c,p.x,p.y,p.z,0.17,0.17,0.17)
		particles.append([m,Vector3(randf_range(-4,4),randf_range(3,7),randf_range(-4,4)),clock])

func purchase(kind,i):
	if guest: buy.rpc_id(1,kind,i)
	else: buy(kind,i)

@rpc("any_peer","unreliable_ordered")
func motion(p:Vector3,a:float,b:bool,f:bool,t:int,moving:bool):
	if guest or not p.is_finite() or not is_finite(a) or p.length()>Terrain.LIMIT+1: return
	var id = multiplayer.get_remote_sender_id()
	var slot = 1
	while slot<8 and players.values().any(func(v):return v[4]==slot): slot+=1
	if players.has(id): slot = players[id][4]
	if t<0 or t>=12 or not state[6]&(1<<t):t=0
	players[id]=[p,a,b,f,slot,t,moving]

@rpc("authority","unreliable_ordered")
func sync(data,pack,g,r,race):
	race_time=race[0]
	race_stage=race[1]
	race_angles=race[2]
	if race.size()>3:
		depleted=race[3]
		var id=multiplayer.get_unique_id()
		if cargo.get(id,0)>0 and race[4].get(id,0)==0:say("Erz verkauft")
		cargo=race[4]
	var flags=PackedByteArray()
	flags.resize(1200)
	for i in 1200:flags[i]=(data[5][i>>3]>>(i&7))&1
	data[5]=flags
	state=data
	players=pack
	gold=g
	speed=r
	if not state[6]&(1<<tool):tool=0

func snapshot():
	var data=state.duplicate()
	var bits=PackedByteArray()
	bits.resize(150)
	for i in 1200:
		if state[5][i]:bits[i>>3]|=1<<(i&7)
	data[5]=bits
	return data

func specialty(i):
	return int(state[5][100*i+33])+int(state[5][100*i+63])+int(state[5][100*i+93])

@rpc("any_peer","reliable")
func power():
	if guest or state[0]>=100:return
	var id=multiplayer.get_remote_sender_id()
	if not id:id=1
	if not players.has(id) or action_times.get(id,0)>tick:return
	var u=players[id]
	if u[0].length()>radius()+(4.2 if u[5]>=7 else 3.0):return
	var t=u[5]
	var delay=160-10*specialty(9)
	action_times[id]=tick+delay
	var damage=pow(1.21,state[0])*POWER[t]*(1+state[4][0]*0.15)*(1+state[4][2]*0.1)
	if t in [1,2,4,7,10]:
		state[1]=max(0.0,state[1]-damage*(3+specialty(2)))
		state[2]+=damage*3
		state[9]=min(31,state[9]+10)
	elif t in [3,6,9,11]:
		state[2]+=damage*(6+specialty(6))
		gold=max(gold,24+specialty(7)*6)
	else:
		charge[id]=tick+45+specialty(0)*5
	power_fx(id,u[0],t,delay)
	if online:power_fx.rpc(id,u[0],t,delay)

@rpc("authority","reliable")
func power_fx(id,at,t,delay):
	burst(at+Vector3.UP*2,"ffdc47" if t%2 else "6ceee6",24)
	if id==multiplayer.get_unique_id():
		game_time=tick+delay
		say(POWERS[t]+"!")
		crunch.pitch_scale=0.54
		if DisplayServer.get_name()!="headless":crunch.play()

func gate_pos():
	var a=race_angles+race_stage*1.35
	return Vector3(sin(a),0,cos(a))*(radius()+6)

func sprint_event():
	if state[0]>=100:
		race_time=0
		return
	if tick%900==340:
		race_time=220
		race_stage=0
		race_angles=atan2(pos.x,pos.z)+0.4
	if race_time<=0:return
	race_time-=1
	for u in players.values():
		if u[0].distance_to(gate_pos())<2.1:
			race_stage+=1
			if race_stage==3:
				race_time=0
				state[2]+=pow(1.21,state[0])*100
				gold=max(gold,180)
				break

func simulate():
	var n = state[0]
	if n>=100:
		speed=0
		return
	var p = state[4]
	if tick%750==600: gold=100+p[7]*20
	gold=max(0,gold-1)
	var k = pow(1.21,n)*(1+p[8]*0.06)
	var auto_power = 0.0
	for i in 10: auto_power+=state[3][i]*(1+(i%5)*0.25)*(1 if i<5 else 0.72)
	speed=k*auto_power*0.019*(1+p[3]*0.15)*(1+p[4]*0.15)*(1+p[5]*0.1)
	state[10]=max(0,state[10]-1)
	speed*=1+specialty(3)*0.07+specialty(4)*0.06*(1 if gold else 0)+specialty(5)*0.02*min(5,players.size())
	for id in players:
		var u=players[id]
		var t=u[5]
		if u[2] and u[0].length()<=radius()+(4.2 if t>=7 else 3.0):
			var spot=target(u[0])
			var power=POWER[t]*(1+p[11]*0.16 if t>=7 else 1.0)
			if charge.get(id,0)>tick:power*=2.0
			if t>=7 and u[6]:power*=1+specialty(11)*0.2
			if spot!=-1:
				power*=1.6+p[10]*0.18
				state[9]+=1
				if state[9]>=32:
					state[9]=0
					state[8]|=1<<spot
					state[7]+=1
					state[2]+=k*15
					state[10]=140+specialty(10)*30
			speed+=power*k*(1+p[0]*0.15)*(1+p[2]*0.1)*(3+specialty(1) if randf()<p[1]*0.05 else 1)
	speed*=1+specialty(8)*0.025*min(players.size(),4)
	speed*=(3 if gold>0 else 1)*(1.55 if state[10]>0 else 1)/(1+0.695*(players.size()-1))
	
	var damage = min(state[1],speed/10)
	state[2]+=damage*(1+p[6]*0.1)
	state[1]-=damage
	if state[1]<=0:
		state[0]+=1
		state[8]=0
		state[9]=0
		state[1]=hp(n+1) if n<99 else 0
		save()
	if tick%50==0: save()

func _process(dt):
	clock+=dt
	timer+=dt
	ping-=dt
	message_time-=dt
	if chosen and state[6]&(1<<chosen):
		tool=chosen
		chosen=0
	if page in [0,1,3] and not at_base(pos):show_menu(-1)
	for j in range(particles.size()-1,-1,-1):
		var item=particles[j]
		item[1].y-=16*dt
		item[0].position+=item[1]*dt
		item[0].rotate_x(dt*9)
		if clock-item[2]>0.75 or item[0].position.y<moon.ground(item[0].position):
			item[0].queue_free()
			particles.remove_at(j)
	for rotor in get_tree().get_nodes_in_group("rotors"):rotor.rotate_y(dt*10)
	for w in get_tree().get_nodes_in_group("tires"):
		if w.get_parent().get_meta("rolling",true):w.rotate_x(dt*10)
	for i in 3:
		var c=caches[i]
		c.visible=state[0]<100 and not state[8]&(1<<i)
		c.position=pocket(i)+Vector3.UP*min(1.75,radius()*0.43)
		c.rotation.y=atan2(c.position.x,c.position.z)
		c.scale=Vector3.ONE*min(1.0,radius()*0.32)
		c.get_node("Gem").rotation.y=clock*2
		c.get_node("Gem").position.y=sin(clock*3)*0.14
	if previous_finds!=state[7]:
		if previous_finds>=0 and previous_finds<state[7]:
			burst(pos+Vector3.UP*2,"5affdf",16)
			say("Kern gefunden!   +1 Talentpunkt   •   14 s Turboschub")
		previous_finds=state[7]
	ring.visible=race_time>0
	ring.position=gate_pos()+Vector3.UP*1.71
	ring.rotation.y=race_angles+race_stage*1.35+PI/2
	ring.rotation.z=clock
	race_label.position=Vector3(0,2.4,0).rotated(Vector3.FORWARD,clock)
	race_label.text="Sprint   %d / 3"%(race_stage+1)
	for dish in moon.masts:dish.rotation.y=clock*0.26
	for i in moon.deposits.size():moon.deposits[i].visible=not (depleted & (1<<i))
	visor.queue_redraw()
	var d = Vector3.ZERO
	var biting = page<0 and not visor.chart and not visor.help and (Input.is_key_pressed(KEY_SPACE) or (Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)))
	if page<0 and not visor.chart and not visor.help:
		d=Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),0,int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized().rotated(Vector3.UP,yaw)
		walk_time+=dt*min(1.0,d.length())
		pos+=d*min(dt,0.12)*(24 if tool>=7 else 10)*(1+state[4][9]*0.06)
		if d.length()>0: angle=atan2(d.x,d.z)
	pos+=knock*dt
	knock=knock.move_toward(Vector3.ZERO,dt*62)
	if pos.length()<0.01:pos=Vector3.BACK
	pos.y=0
	pos=moon.resolve(pos,1.3 if tool>=7 else 0.63)
	if state[0]<100:pos=pos.normalized()*max(pos.length(),radius()+(2.2 if tool>=7 else 0.94))
	if biting:
		var ore=ore_near(pos)
		if ore>=0:
			if tick%3==0 and particles.size()<12:burst(moon.deposits[ore].position+Vector3.UP*2,"ffb131",5)
			var to=moon.deposits[ore].position-pos
			angle=atan2(to.x,to.z)
		elif pos.length()<radius()+5:angle=atan2(-pos.x,-pos.z)
	while timer>=0.1:
		timer-=0.1
		tick+=1
		if guest:
			if linked: motion.rpc_id(1,pos,angle,biting,ping>0,tool,d.length()>0)
		else:
			players[1]=[pos,angle,biting,ping>0,0,tool,d.length()>0]
			sprint_event()
			freight()
			simulate()
			if online: sync.rpc(snapshot(),players,gold,speed,[race_time,race_stage,race_angles,depleted,cargo])
		if biting and pos.length()<=radius()+(4.2 if tool>=7 else 3) and tick%3==0 and state[0]<100:
			burst(pos.normalized()*radius()+Vector3.UP*1.35,"ffbb31",4)
			crunch.pitch_scale=randf_range(0.9,1.2)
			if DisplayServer.get_name()!="headless":crunch.play()
		refresh()
	for id in models.keys():
		if not players.has(id):
			models[id].queue_free()
			models.erase(id)
			axes.erase(id)
			limbs.erase(id)
			rank_by_id.erase(id)
	for id in players:
		var v=players[id]
		if not models.has(id):
			var rig=Node3D.new()
			add_child(rig)
			models[id]=rig
			rig.position=v[0]
			var mouse=model("Mouse"+str(v[4]))
			mouse.reparent(rig,false)
			mouse.name="Pilot"
			moon.pack(mouse)
			limbs[id]=preload("res://MouseMotion.gd").new()
			limbs[id].bind(mouse)
			var glove=factory.pivot(rig,0.7,1,0.6,"Glove")
			factory.ball(glove,"ee4144",0,0,0,0.49)
			factory.ball(glove,"ffad35",-0.34,0,0.12,0.21)
		var m=models[id]
		var own=linked and id==multiplayer.get_unique_id()
		var t=tool if own else v[5]
		var pilot=m.get_node("Pilot")
		var rank=4 if state[0]==100 else (3 if state[7]>=60 else (2 if state[7]>=25 else (1 if state[7]>=5 else 0)))
		if rank_by_id.get(id,-1)!=rank:
			rank_by_id[id]=rank
			if pilot.has_node("Hat"):
				var hat=pilot.get_node("Hat")
				pilot.remove_child(hat)
				hat.queue_free()
			if rank:factory.hat(pilot,rank)
		if axes.get(id,-1)!=t:
			for key in ["Kart","Pilot/Hand"]:
				if m.has_node(key):
					var old=m.get_node(key)
					old.get_parent().remove_child(old)
					old.queue_free()
			axes[id]=t
			if t>=7:factory.vehicle(m,t-7)
			elif t:factory.gear(pilot,t)
		var phase=clock*11+id%10
		var active=v[2]
		limbs[id].pose(phase,v[6],active,t>=7,t>0)
		m.position=pos if own else m.position.lerp(v[0],min(1,dt*15))
		m.rotation.y=lerp_angle(m.rotation.y,angle if own else v[1],1-exp(-20*dt))
		if t>=7:
			var kart=m.get_node("Kart")
			kart.set_meta("rolling",v[6])
			kart.rotation.z=0.034*sin(phase) if v[6] else 0.0
			kart.rotation.x=0.035*sin(phase*2) if active else 0.0
		var step=abs(sin(phase)) if v[6] else 0.0
		if v[3] and not m.get_meta("jumping",false):m.set_meta("jump_start",clock)
		m.set_meta("jumping",v[3])
		var jump=sin(clamp(ping/0.55,0,1)*PI) if own else sin(clamp((clock-m.get_meta("jump_start",-5.0))/0.55,0,1)*PI)
		m.position.y=moon.ground(m.position)+jump*1.35
		m.visible=not (own and eyes and t<7)
		pilot.position.y=(1.03 if t>=7 else 0.0)+step*(0.055 if t>=7 else 0.18)+0.03*sin(clock*4)
		pilot.rotation.x=(0.16+sin(phase*1.8)*0.16) if active else step*0.09
		pilot.rotation.z=sin(phase)*step*0.1
		pilot.scale.y=1.0+0.035*sin(phase*2)*step
		if pilot.has_node("Hand"):
			pilot.get_node("Hand").rotation.x=0.45+sin(phase*1.8)*1.13 if active else 0.19+step*0.4
		var glove=m.get_node("Glove")
		var elapsed=clock-gesture.get(id,[-5,false])[0]
		glove.visible=elapsed<0.39
		if glove.visible:
			var extension=sin(elapsed*PI/0.39)
			glove.position=Vector3(0.64,1.3,0.8+1.6*extension)
			glove.scale=Vector3.ONE*(1.55 if gesture[id][1] else 1.0)

	$Cheese.visible=state[0]<100
	$Cheese.scale=Vector3.ONE*max(0.001,radius()/10)
	for i in 10:
		var bot=bots[i]
		bot.visible=state[3][i]>0 and state[0]<100
		var a=clock*0.32+i*TAU/10
		bot.position=Vector3(sin(a)*(radius()+1.4),(3.0 if i==2 else (0.9 if i<5 else 0.0))+0.13*sin(clock*12),cos(a)*(radius()+1.4))
		bot.rotation.y=a+PI
	camera_move(biting)

func camera_move(active):
	var h=moon.ground(pos)
	var hero=pos+Vector3.UP*(h+2.0+sin(clamp(ping/0.55,0,1)*PI)*1.35)
	var first=eyes and tool<7
	var facing=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
	var behind=facing.z
	var cam=$Camera
	cam.global_basis=facing
	if first:
		cam.position=hero+Vector3.UP*0.065*sin(walk_time*11)
	else:
		var distance=9.0 if tool>=7 else 7.4
		var focus=hero+Vector3.UP*(1.55 if tool>=7 else 0.94)
		for j in 16:
			var sample=focus+behind*distance*(j+1)/16
			var flat=Vector3(sample.x,0,sample.z)
			if (flat.length()<radius()+0.55 and sample.y<radius()*0.8) or moon.resolve(flat,0.22).distance_to(flat)>0.01 or sample.y<moon.ground(flat)+0.4:
				distance=max(0.35,distance*j/16)
				break
		cam.position=focus+behind*distance
		if models.has(multiplayer.get_unique_id()) and distance<1.6:models[multiplayer.get_unique_id()].hide()
	if held_id!=tool:
		if held_mesh:held_mesh.queue_free()
		held_id=tool
		held_mesh=factory.pivot(cam)
		factory.ball(held_mesh,"ad8067",0,0,0,0.22,0.22,0.32)
		factory.tube(held_mesh,"ef6227",0,-0.25,0,0.23,0.19)
		if tool>0 and tool<7:
			var gear=factory.gear(held_mesh,tool)
			gear.position=Vector3.ZERO
			gear.rotation=Vector3(-0.12,[0.0,1.47,1.38,-1.23,2.52,-1.21,0.6][tool],0.26)
		else:
			for i in 3:factory.ball(held_mesh,"edb3a5",i*0.115-0.115,0.1,-0.18,0.087)
	held_mesh.visible=first
	held_mesh.scale=Vector3.ONE*0.36
	held_mesh.position=Vector3(0.52,-0.36+sin(walk_time*10)*0.018,-0.79)
	held_mesh.rotation.x=-0.22-(0.64+sin(clock*18)*0.68 if active else 0.0)

func station_near(p):
	for i in moon.station_pos.size():
		if p.distance_to(moon.station_pos[i])<=7.9:return i
	return -1

func ore_near(p):
	for i in moon.deposits.size():
		if depleted&(1<<i):continue
		var v=moon.deposits[i].position
		if Vector2(v.x-p.x,v.z-p.z).length()<=4.3:return i
	return -1

func freight():
	if tick%1800==0:
		depleted=0
		ore_timer.clear()
	for id in players:
		var u=players[id]
		var load_count=cargo.get(id,0)
		if at_base(u[0]) and load_count>0:
			state[2]+=load_count*50*pow(1.21,state[0])
			cargo[id]=0
			if id==1:say("%d Proben verkauft"%load_count)
			save()
		if not u[2] or load_count>=6:continue
		var i=ore_near(u[0])
		if i<0:continue
		ore_timer[i]=ore_timer.get(i,0)+POWER[u[5]]
		if ore_timer[i]>=9:
			cargo[id]=load_count+1
			depleted|=1<<i
			ore_timer.erase(i)

func _unhandled_input(e):
	if e is InputEventMouseButton and e.pressed and page<0:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if e is InputEventMouseMotion and page<0 and not visor.chart and not visor.help and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw-=e.relative.x*0.003
		pitch=clamp(pitch-e.relative.y*0.003,-1.12,1.04)
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			if page>=0:show_menu(-1)
			elif visor.chart or visor.help:
				visor.chart=false
				visor.help=false
			else:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			return
		if page==2:return
		if e.keycode==KEY_TAB:
			visor.chart=false
			visor.help=false
			show_menu(2)
		if e.keycode==KEY_N:
			muted=not muted
			AudioServer.set_bus_mute(0,muted)
			say("Ton aus" if muted else "Ton an")
		if e.keycode==KEY_M and page<0:
			visor.chart=not visor.chart
			visor.help=false
		if e.keycode==KEY_H and page<0:
			visor.help=not visor.help
			visor.chart=false
		if visor.chart or visor.help:return
		if e.keycode==KEY_V:eyes=not eyes
		if e.keycode==KEY_SHIFT and page<0:
			if guest and linked:power.rpc_id(1)
			elif not guest:power()
		if e.keycode==KEY_Q and page<0:cycle()
		if e.keycode in [KEY_R,KEY_G] and page<0:
			if guest and linked:smack.rpc_id(1,e.keycode==KEY_G)
			elif not guest:smack(e.keycode==KEY_G)
		if e.keycode==KEY_E:
			if station_near(pos)>0:
				pos=BASE
				yaw=0.48
				pitch=-0.08
			else:show_menu(3)
		if e.keycode==KEY_B:show_menu(0)
		if e.keycode==KEY_T:show_menu(1)
		if e.keycode==KEY_F:
			ping=0.55
			crunch.pitch_scale=2
			if DisplayServer.get_name()!="headless":crunch.play()

func style(color):
	var s=StyleBoxFlat.new()
	s.bg_color=Color("111c2afc" if color=="ffebbb" else ("ef872e" if color in ["ffcb39","ffdb62"] else ("1c2938" if color=="e8ddc6" else "283b4c")))
	s.border_color=Color("5e7385")
	s.border_width_bottom=1
	s.set_corner_radius_all(3)
	return s

func widget(parent,text,x,y,w,h,action=null,color="fff8dc",font=19):
	var b=Button.new()
	parent.add_child(b)
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	b.text=text
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",font)
	for kind in ["normal","hover","pressed","disabled"]:
		b.add_theme_color_override("font_"+("color" if kind=="normal" else kind+"_color"),Color("fff9e8" if kind!="disabled" else "a0b2c2"))
		b.add_theme_stylebox_override(kind,style(color if kind=="normal" else ("e8ddc6" if kind=="disabled" else "ffdb62")))
	if action: b.pressed.connect(action)
	else: b.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return b

func build_ui():
	add_child(ui)
	visor.g=self
	visor.mouse_filter=Control.MOUSE_FILTER_IGNORE
	visor.size=Vector2(1280,720)
	ui.add_child(visor)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	action_hud=Label.new()
	tip=Label.new()
	ui.add_child(action_hud)
	ui.add_child(tip)
	action_hud.hide()
	tip.hide()
	ui.add_child(menu)
	menu.add_child(atlas)
	atlas.position=Vector2(18,76)
	atlas.size=Vector2(888,550)
	atlas.hide()
	menu.position=Vector2(280,120)
	menu.size=Vector2(720,455)
	menu.add_theme_stylebox_override("panel",style("ffebbb"))
	menu.hide()
	address=LineEdit.new()
	address.text="127.0.0.1"
	menu.add_child(address)
	address.position=Vector2(55,203)
	address.size=Vector2(356,56)
	address.add_theme_font_size_override("font_size",20)

func show_menu(which):
	if which in [0,1,3] and not at_base(pos):
		say("Käufe nur im Hauptdock! Folge dem gelben Pfeil.")
		return
	page=which if page!=which else -1
	menu.visible=page>=0
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if page>=0 else Input.MOUSE_MODE_CAPTURED
	address.visible=page==2 and not online
	for child in menu.get_children():
		if child!=address and child!=atlas: child.queue_free()
	bench=null
	if page<0:
		refresh()
		return
	menu.size=Vector2(1200,644) if page==1 else (Vector2(920,510) if page!=2 else Vector2(720,455))
	menu.position=(Vector2(1280,720)-menu.size)*0.5
	atlas.visible=page==1
	if page==1:
		atlas.last_key=Vector2(-1,-1)
		widget(menu,"Talentatlas    /    1.200 Knoten          Ziehen zum Verschieben   •   Mausrad zum Zoomen",18,12,1010,51)
		widget(menu,"Zurück",1040,12,142,51,show_menu.bind(-1))
		description=widget(menu,"",920,76,260,280,null,"fff8dc",17)
		unlock=widget(menu,"Lernen",920,370,260,54,func():purchase(5,atlas.selected),"ffcb39")
		widget(menu,"Zur Mitte",920,437,260,51,reset_view)
		widget(menu,"Gesamtansicht",920,501,260,51,overview)
		widget(menu,"Neu verteilen",920,565,260,51,refund)
		refresh()
		return
	if page==2:widget(menu,"BANDE",22,18,565,52)
	else:
		widget(menu,"B   Maschinen",18,16,203,52,show_menu.bind(0),"ffcb39" if page==0 else "fff8dc")
		widget(menu,"E   Ausrüstung",232,16,210,52,show_menu.bind(3),"ffcb39" if page==3 else "fff8dc")
		widget(menu,"T   Talente",454,16,202,52,show_menu.bind(1))
		widget(menu,"Zurück",775,16,124,52,show_menu.bind(-1))
		bench=preload("res://Workbench.gd").new()
		menu.add_child(bench)
		bench.setup(self,page)
		refresh()
		return
	widget(menu,"Zurück",600,18,100,52,show_menu.bind(-1))
	if page==2:
		if online:
			widget(menu,"Gast" if guest else "Host   •   UDP 27844",55,112,610,65)
			widget(menu,"Verbindung trennen",55,205,610,60,leave)
		else:
			widget(menu,"Spiel hosten",55,105,610,60,host,"ffcb39")
			widget(menu,"IP beitreten",427,203,238,56,join_game)
			widget(menu,"Der Host speichert den gemeinsamen Fortschritt.",55,300,610,54,null,"fff8dc",16)
		if state[0]==100 and not guest:
			widget(menu,"Neue Runde",55,370,610,54,restart)
		return
func select_item(i):
	if page==3 and state[6]&(1<<i):
		tool=i
		show_menu(-1)
	elif page==0 and Input.is_key_pressed(KEY_SHIFT):purchase(6,i)
	else:purchase(page,i)

func refund():
	if guest:
		say("Nur der Host kann den Baum zurücksetzen.")
		return
	var prompt=ConfirmationDialog.new()
	prompt.dialog_text="Alle Talente der Bande zurücksetzen und Punkte erstatten?"
	menu.add_child(prompt)
	prompt.confirmed.connect(func():purchase(4,0))
	prompt.popup_centered()

func reset_view():
	atlas.center=atlas.size*0.5
	atlas.zoom=0.76
	atlas.queue_redraw()

func overview():
	reset_view()
	atlas.zoom=0.12

func restart():
	state=fresh()
	depleted=0
	cargo.clear()
	ore_timer.clear()
	race_time=0
	gold=0
	tool=0
	chosen=0
	save()
	show_menu(-1)

func fmt(v):
	var i=0
	while v>=1000 and i<5:
		v/=1000.0
		i+=1
	return ("%.1f"%v)+[""," K"," Mio"," Mrd"," Bio"," Brd"][i]

func refresh():
	var new_zone=min(4,int(state[0]/20))
	if zone!=new_zone:
		zone=new_zone
		for mat in rind:mat.albedo_color=Color(COLORS[zone])
	if state[0]==100 and not result:
		result=true
		burst(pos+Vector3.UP*4,"ffd84a",90)
		burst(pos+Vector3.UP*3,"ff82bc",70)
	elif state[0]<100:result=false
	action_hud.text="Shift   "+(POWERS[tool] if tick>=game_time else "%d s"%ceil((game_time-tick)/10.0))
	action_hud.tooltip_text="Spezialfähigkeit am Käse"
	tip.text="Tab   /   Bande     •     Esc   /   Zurück"
	if target(pos)>=0:tip.text="Kristallader    •    Leertaste halten    •    %d %% freigelegt"%int(state[9]*100/32)
	if state[7]==1 and not (state[6]&2) and not at_base(pos):tip.text="Erster Kern! Im Hauptdock wartet die Spitzhacke für 12 Krümel."
	if state[10]>0:tip.text="Kernturbo ×1,55   •   %d s"%ceil(state[10]/10.0)
	if gold>0:tip.text="Goldrausch   ×3    •    %d s"%ceil(gold/10.0)
	if at_base(pos):tip.text="Hauptdock    •    E Ausrüstung    •    B Maschinen    •    T Talente"
	if race_time>0 and not at_base(pos):
		var to_gate=(gate_pos()-pos).rotated(Vector3.UP,-yaw)
		var heading=["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(to_gate.x,-to_gate.z)*4/PI),8)]
		tip.text="Goldsprint   •   Durch Tor %d / 3 laufen   •   %s %d m   •   %d s"%[race_stage+1,heading,ceil(to_gate.length()),ceil(race_time/10.0)]
	if page==2:tip.text="UDP 27844     /     Esc zum Schließen"
	if page==0:tip.text="Shift + Klick kauft die maximal bezahlbare Stufe einer Maschine."
	if page==3:tip.text="Kerne bleiben erhalten. Mit Q wechselst du auch unterwegs das Werkzeug."
	if message_time>0:tip.text=notice
	if state[0]>=100:tip.text="Geschafft! 100 Schichten abgebaut. Neue Runde im Bandenmenü."
	if not linked:tip.text="Verbinde …"
	if page==1:tip.text="Goldene Quadrate markieren Spezialtalente. Grün zeigt den günstigsten Pfad."
	visor.queue_redraw()
	if page==1:
		atlas.update_path()
		var j=atlas.selected
		var b=int(j/100)
		var factor=1.8 if j%10 in [3,6,9] else 1.0
		description.text="%d TP verfügbar\n\n%s   •   %d\n%s\n\n+%.2f %s\n%s\n\n%s"%[points(),Atlas.NAMES[b],int(j%100/10)+1,Atlas.NICK[j%10],Atlas.SCALE[b]*factor,"s" if b==7 else "%",Atlas.BONUS[b],"Gelernt" if state[5][j] else ("1 TP" if atlas.reachable(j) else "Pfad: %d TP"%atlas.route.size())]
		if j%100 in [33,63,93]:
			description.text+="\n★ "+["Wut +0,5 s","Kritfaktor +1","Stoß +1 Schlag","Automatik +7 %","Goldauto +6 %","Auto +2 % je Maus","Beute +1 Schlag","Goldskill +0,6 s","Team +2,5 % je Maus","Ladezeit −1 s","Turbo +3 s","Fahrt +20 %"][b]
		unlock.text="Pfad lernen   •   %d TP"%atlas.route.size() if atlas.route.size()>1 else "Lernen"
		unlock.disabled=atlas.route.is_empty() or atlas.route.size()>points()
		if cached_tree!=points():
			cached_tree=points()
			atlas.queue_redraw()
	if bench:bench.update_prices()
