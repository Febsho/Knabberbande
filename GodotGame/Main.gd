extends Node3D

const PORT = 27844
const MACHINES = ["Klappergebiss","Reiben-Rover","Fondue-Topf","Gouda-Laser","Laibbohrer","Mahlmobil","Butterstampfer","Saugschnecke","Gabelblitz","Kernschmelzer"]
const Terrain=preload("res://Pantry.gd")
const BASE=Terrain.HUB
var pantry=Terrain.new()
var visor=preload("res://Visor.gd").new()
var pitch=0.12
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
const Upgrades=preload("res://Upgrades.gd")
var upgrades
var crit_until=0.0
var lucky=[]
var factory=preload("res://Factory.gd").new()
var caches=[]
var tool=0
var last_hand=0
var preferred_kart=0
var axes={}
var knock=Vector3.ZERO
var cooldown={}
var gesture={}
var message_time=0.0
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
const POWERS=["Nagerwut","Rindenspalter","Wumm!","Parmesanregen","Tiefenstoß","Sägefieber","Sternenregen","Vollgas","Quirlsturm","Saugschub","Dreifachstoß","Supernova"]
const SKINS=["Gouda-Gigant","Cheddar-Klippe","Emmentaler","Parmesankern","Bergkäse"]
const COLORS=["ffffff","ffad67","fff8a4","ffce97","affff9"]
var zone=-1
var rind=[]
var game_time=0
var result=false
var particles=[]
var chosen=0
var previous_finds=-1

func fresh():
	# Slots 4 and 5 store the upgrade levels and save format version.
	return [0,45.0,0.0,[0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0],2,1,0,0,0,0]

func migrate(data):
	if data[5] is PackedByteArray:
		# Earned points are reconstructed from layers and cores, so no refund counter is needed.
		data[4]=[0,0,0,0,0,0]
		data[5]=2
		say("Alle Talentpunkte sind wieder verfügbar. Am Mäusebau T drücken.")
	return data

var players = {}
var models = {}
var bots = []
var pos = Vector3(8,0,137)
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
	return factory.asset(self,key)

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
			if mat and mat.resource_name.begins_with("Curd"):
				rind.append(mat)
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("92dcff")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff7f2")
	env.ambient_light_energy = 0.65
	$Camera.environment = env
	add_child(pantry)
	pantry.build(env)
	$Camera.fov=65
	$Camera.far=950
	$Sun.shadow_enabled=true
	$Sun.directional_shadow_max_distance=108
	$Sun.rotation_degrees=Vector3(-32,-42,0)
	$Sun.light_energy=0.66
	$Sun.light_color=Color("fff0d3")
	for i in 5:
		bots.append(model("Bot"+str(i)))
	for i in 5:
		var frame=Node3D.new()
		add_child(frame)
		factory.vehicle(frame,i)
		frame.scale=Vector3.ONE*0.68
		bots.append(frame)
	ring=factory.asset(self,"Gate")
	race_label=factory.signboard(ring,"",0,2.4,0,0.009)
	for i in 3:caches.append(factory.cache(self,i))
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
			if data.size()==11:
				if data[5] is PackedByteArray and not FileAccess.file_exists(path+".atlas"):
					var backup=FileAccess.open(path+".atlas",FileAccess.WRITE)
					if backup:backup.store_var(data)
				state=migrate(data)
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
	return 60*pow(1-state[0]/100.0,1.0/3)

func hp(n):
	return round((45+min(n,10)*71+n*n*3.65)*pow(1.21,n))

func machine_level(i):
	return i*20 if i<5 else 5+20*(i-5)

func price(i):
	return ceil(25*pow(1.21,machine_level(i)+state[3][i]*2))

func tool_price(i):
	return ceil((12+33*(i-1))*pow(1.21,LEVEL[i]))

func points():
	var total=4+state[0]*6+state[7]
	for level in state[4]:total-=Upgrades.SPENT[level]
	return total

func cargo_limit():
	return 6+state[4][3]

func layer_power():
	return pow(1.21,state[0])*(1.0+0.00014*state[0]*state[0])

func at_base(where):
	return where.distance_to(BASE)<=7.9

func available(kind,i):
	match kind:
		0,6:return i>=0 and i<10 and state[0]>=machine_level(i) and state[2]>=price(i)
		1:return i>=0 and i<6 and state[4][i]<5 and points()>=Upgrades.cost(state[4][i])
		3:return i>0 and i<12 and not state[6]&(1<<i) and state[0]>=LEVEL[i] and state[7]>=FIND[i] and state[2]>=tool_price(i)
		4:return state[4].count(0)<6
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
		1:
			state[4][i]+=1
		3:
			state[2]-=tool_price(i)
			state[6]|=1<<i
			if id==1:select_loadout(i)
			else:equip.rpc_id(id,i)
		4:
			state[4].fill(0)
	save()

@rpc("authority","reliable")
func equip(i):
	chosen=i

func select_loadout(i):
	if i<7:
		tool=i
		return
	preferred_kart=i
	if tool>=7:toggle_ride()
	say(TOOLS[i]+" bereit   ·   X zum Einsteigen")

func toggle_ride():
	if tool>=7:
		tool=last_hand if state[6]&(1<<last_hand) else 0
		return
	if preferred_kart<7 or not state[6]&(1<<preferred_kart):
		preferred_kart=0
		for i in range(11,6,-1):
			if state[6]&(1<<i):
				preferred_kart=i
				break
	if not preferred_kart:
		say("Fahrzeuge gibt es im Mäusebau")
		return
	last_hand=tool
	tool=preferred_kart

func cycle():
	if tool>=7:
		toggle_ride()
		return
	for j in 7:
		tool=(tool+1)%7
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
	if race.size()>5 and multiplayer.get_unique_id() in race[5]:
		crit_until=clock+0.34
	if race.size()>3:
		depleted=race[3]
		var id=multiplayer.get_unique_id()
		if cargo.get(id,0)>0 and race[4].get(id,0)==0:say("Nüsse verkauft")
		cargo=race[4]
	state=data
	players=pack
	gold=g
	speed=r
	if not state[6]&(1<<tool):tool=0

func snapshot():
	return state.duplicate(true)

@rpc("any_peer","reliable")
func power():
	if guest or state[0]>=100:return
	var id=multiplayer.get_remote_sender_id()
	if not id:id=1
	if not players.has(id) or action_times.get(id,0)>tick:return
	var u=players[id]
	if u[0].length()>radius()+(4.2 if u[5]>=7 else 3.0):return
	var t=u[5]
	var delay=160-20*state[4][5]
	action_times[id]=tick+delay
	var damage=layer_power()*POWER[t]*(1+state[4][0]*0.4)
	if t in [1,2,4,7,10]:
		state[1]=max(0.0,state[1]-damage*3)
		state[2]+=damage*3
		state[9]=min(31,state[9]+10)
	elif t in [3,6,9,11]:
		state[2]+=damage*6
		gold=max(gold,24+state[4][4]*6)
	else:
		charge[id]=tick+45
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
	var a=race_angles+race_stage*0.96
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
	lucky.clear()
	var n = state[0]
	if n>=100:
		speed=0
		return
	var p = state[4]
	if tick%750==600:gold=max(gold,100+p[4]*30)
	gold=max(0,gold-1)
	var k=layer_power()
	var auto_power = 0.0
	for i in 10: auto_power+=state[3][i]*(1+(i%5)*0.25)*(1 if i<5 else 0.72)
	speed=k*auto_power*0.012*(1+p[1]*0.8)
	state[10]=max(0,state[10]-1)
	for id in players:
		var u=players[id]
		var t=u[5]
		if u[2] and u[0].length()<=radius()+(4.2 if t>=7 else 3.0):
			var spot=target(u[0])
			var power=POWER[t]
			if charge.get(id,0)>tick:power*=2.0
			if spot!=-1:
				power*=1.6
				state[9]+=1
				if state[9]>=32:
					state[9]=0
					state[8]|=1<<spot
					state[7]+=1
					state[2]+=k*15
					state[10]=140
			if randf()<p[2]*0.10:
				power*=3
				lucky.append(id)
				if id==1:crit_until=clock+0.34
			speed+=power*k*(1+p[0]*0.4)
	speed*=(3 if gold>0 else 1)*(1.55 if state[10]>0 else 1)/(1+0.62*(players.size()-1))
	
	var damage = min(state[1],speed/10)
	state[2]+=damage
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
		select_loadout(chosen)
		chosen=0
	if page in [0,1,3] and not at_base(pos):show_menu(-1)
	for j in range(particles.size()-1,-1,-1):
		var item=particles[j]
		item[1].y-=16*dt
		item[0].position+=item[1]*dt
		item[0].rotate_x(dt*9)
		if clock-item[2]>0.75 or item[0].position.y<pantry.ground(item[0].position):
			item[0].queue_free()
			particles.remove_at(j)
	for rotor in get_tree().get_nodes_in_group("RotorZ"):rotor.rotate_z(dt*10)
	for rotor in get_tree().get_nodes_in_group("RotorX"):rotor.rotate_x(dt*10)
	for jaw in get_tree().get_nodes_in_group("Jaw"):jaw.rotation.x=sin(clock*12)*0.18
	for w in get_tree().get_nodes_in_group("Tire"):
		if w.get_parent().get_meta("rolling",true):w.rotate_x(dt*6)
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
	ring.rotation.y=race_angles+race_stage*0.96+PI/2
	ring.rotation.z=clock
	race_label.position=Vector3(0,2.4,0).rotated(Vector3.FORWARD,clock)
	race_label.text="Sprint   %d / 3"%(race_stage+1)
	pantry.floor_mat.set_shader_parameter("radius",radius())
	for i in pantry.deposits.size():pantry.deposits[i].visible=not (depleted & (1<<i))
	visor.queue_redraw()
	var d = Vector3.ZERO
	var biting = page<0 and not visor.chart and not visor.help and (Input.is_key_pressed(KEY_SPACE) or (Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)))
	if page<0 and not visor.chart and not visor.help:
		d=Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),0,int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized().rotated(Vector3.UP,yaw)
		walk_time+=dt*min(1.0,d.length())
		pos+=d*min(dt,0.12)*(24 if tool>=7 else 10)*(1+state[4][3]*0.12)
		if d.length()>0: angle=atan2(d.x,d.z)
	pos+=knock*dt
	knock=knock.move_toward(Vector3.ZERO,dt*62)
	if pos.length()<0.01:pos=Vector3.BACK
	pos.y=0
	pos=pantry.resolve(pos,1.3 if tool>=7 else 0.63)
	if state[0]<100:pos=pos.normalized()*max(pos.length(),radius()+(2.2 if tool>=7 else 0.94))
	if biting:
		var ore=ore_near(pos)
		if ore>=0:
			if tick%3==0 and particles.size()<12:burst(pantry.deposits[ore].position+Vector3.UP*2,"ffb131",5)
			var to=pantry.deposits[ore].position-pos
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
			if online: sync.rpc(snapshot(),players,gold,speed,[race_time,race_stage,race_angles,depleted,cargo,lucky])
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
			pantry.pack(mouse)
			limbs[id]=preload("res://MouseMotion.gd").new()
			limbs[id].bind(mouse)
			var mitt=factory.asset(rig,"Glove",Vector3(0.7,1,0.6))
			mitt.name="Glove"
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
		m.position.y=pantry.ground(m.position)+jump*1.35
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
	var h=pantry.ground(pos)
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
			if (flat.length()<radius()+0.55 and sample.y<radius()*0.8) or pantry.resolve(flat,0.22).distance_to(flat)>0.01 or sample.y<pantry.ground(flat)+0.4:
				distance=max(0.35,distance*j/16)
				break
		cam.position=focus+behind*distance
		if models.has(multiplayer.get_unique_id()) and distance<1.6:models[multiplayer.get_unique_id()].hide()
	if held_id!=tool:
		if held_mesh:held_mesh.queue_free()
		held_id=tool
		held_mesh=factory.asset(cam,"Hand")
		if tool>0 and tool<7:
			var gear=factory.gear(held_mesh,tool)
			gear.position=Vector3.ZERO
			gear.rotation=Vector3(-0.12,[0.0,1.47,1.38,-1.23,2.52,-1.21,0.6][tool],0.26)
	held_mesh.visible=first
	held_mesh.scale=Vector3.ONE*0.36
	held_mesh.position=Vector3(0.52,-0.36+sin(walk_time*10)*0.018,-0.79)
	held_mesh.rotation.x=-0.22-(0.64+sin(clock*18)*0.68 if active else 0.0)

func station_near(p):
	for i in pantry.station_pos.size():
		if p.distance_to(pantry.station_pos[i])<=7.9:return i
	return -1

func ore_near(p):
	for i in pantry.deposits.size():
		if depleted&(1<<i):continue
		var v=pantry.deposits[i].position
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
		if not u[2] or load_count>=cargo_limit():continue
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
		if e.keycode==KEY_X and page<0:toggle_ride()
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
	s.set_corner_radius_all(10)
	match color:
		"ffebbb":
			s.bg_color=Color("2a1c1af7")
			s.set_corner_radius_all(24)
			s.shadow_size=12
			s.shadow_offset=Vector2(0,5)
			s.shadow_color=Color("190f0c55")
		"ffcb39","ffdb62":
			s.bg_color=Color(color)
			s.border_color=Color("bb6f22")
			s.border_width_bottom=3
		"e8ddc6":s.bg_color=Color("ffffff0b")
		"chosen":s.bg_color=Color("ffcc5033")
		"hover":s.bg_color=Color("ffffff19")
		_:s.bg_color=Color.TRANSPARENT
	return s

func widget(parent,text,x,y,w,h,action=null,color="fff8dc",font=19):
	var b=Button.new()
	parent.add_child(b)
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	b.text=text
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",font)
	var primary=color=="ffcb39"
	for kind in ["normal","hover","pressed","disabled"]:
		var ink="362015" if primary else "fff7e2"
		var fill=color
		if kind=="disabled":
			ink="c5b5a6"
			fill="e8ddc6"
		elif kind!="normal":fill="ffdb62" if primary else "hover"
		b.add_theme_color_override("font_"+("color" if kind=="normal" else kind+"_color"),Color(ink))
		b.add_theme_stylebox_override(kind,style(fill))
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
	tip=Label.new()
	ui.add_child(tip)
	tip.hide()
	menu.theme=Theme.new()
	menu.theme.default_font=visor.FONT
	ui.add_child(menu)
	menu.position=Vector2(280,120)
	menu.size=Vector2(720,455)
	menu.add_theme_stylebox_override("panel",style("ffebbb"))
	menu.hide()
	address=LineEdit.new()
	address.text="127.0.0.1"
	address.placeholder_text="IP des Hosts"
	address.add_theme_stylebox_override("normal",style("hover"))
	menu.add_child(address)
	address.position=Vector2(55,203)
	address.size=Vector2(356,56)
	address.add_theme_font_size_override("font_size",20)

func show_menu(which):
	if which in [0,1,3] and not at_base(pos):
		say("Käufe nur im Mäusebau! Folge dem gelben Pfeil.")
		return
	page=which if page!=which else -1
	menu.visible=page>=0
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if page>=0 else Input.MOUSE_MODE_CAPTURED
	address.visible=page==2 and not online
	for child in menu.get_children():
		if child!=address: child.queue_free()
	bench=null
	upgrades=null
	if page<0:
		refresh()
		return
	menu.size=Vector2(920,510) if page!=2 else Vector2(720,455)
	menu.scale=Vector2.ONE*0.92
	menu.position=(Vector2(1280,720)-menu.size*menu.scale)*0.5
	if page==2:widget(menu,"Freunde   ·   %d/8"%players.size(),22,18,565,52,null,"fff8dc",25)
	else:
		widget(menu,"B   Maschinen",18,16,203,52,show_menu.bind(0),"ffcb39" if page==0 else "fff8dc")
		widget(menu,"E   Ausrüstung",232,16,210,52,show_menu.bind(3),"ffcb39" if page==3 else "fff8dc")
		widget(menu,"T   Talente",454,16,202,52,show_menu.bind(1),"ffcb39" if page==1 else "fff8dc")
		widget(menu,"Schließen",768,16,134,52,show_menu.bind(-1))
		if page==1:
			upgrades=Upgrades.new()
			menu.add_child(upgrades)
			upgrades.setup(self)
			refresh()
			return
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
			widget(menu,"Beitreten",427,203,238,56,join_game,"chosen")
			widget(menu,"Der Host speichert den gemeinsamen Fortschritt.",55,300,610,54,null,"fff8dc",16)
		if state[0]==100 and not guest:
			widget(menu,"Neue Runde",55,370,610,54,restart)
		return
func select_item(i):
	if page==3 and state[6]&(1<<i):
		select_loadout(i)
		show_menu(-1)
	elif page==0 and Input.is_key_pressed(KEY_SHIFT):purchase(6,i)
	else:purchase(page,i)

func refund():
	if guest:
		say("Nur der Host kann die Talente zurücksetzen.")
		return
	var prompt=ConfirmationDialog.new()
	prompt.dialog_text="Alle Talente der Bande zurücksetzen und Punkte erstatten?"
	menu.add_child(prompt)
	prompt.confirmed.connect(func():purchase(4,0))
	prompt.popup_centered()

func restart():
	state=fresh()
	depleted=0
	cargo.clear()
	ore_timer.clear()
	race_time=0
	gold=0
	tool=0
	last_hand=0
	preferred_kart=0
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
		for mat in rind:mat.albedo_color=Color("ffbf27")*Color(COLORS[zone])
	if state[0]==100 and not result:
		result=true
		burst(pos+Vector3.UP*4,"ffd84a",90)
		burst(pos+Vector3.UP*3,"ff82bc",70)
	elif state[0]<100:result=false
	tip.text="Tab   /   Bande     •     Esc   /   Zurück"
	if target(pos)>=0:tip.text="Kristallader    •    Leertaste halten    •    %d %% freigelegt"%int(state[9]*100/32)
	if state[7]==1 and not (state[6]&2) and not at_base(pos):tip.text="Erster Kern! Im Mäusebau wartet die Spitzhacke für 12 Krümel."
	if state[10]>0:tip.text="Kernturbo ×1,55   •   %d s"%ceil(state[10]/10.0)
	if gold>0:tip.text="Goldrausch   ×3    •    %d s"%ceil(gold/10.0)
	if at_base(pos):tip.text="Mäusebau    •    E Ausrüstung    •    B Maschinen    •    T Talente"
	if race_time>0 and not at_base(pos):
		var to_gate=(gate_pos()-pos).rotated(Vector3.UP,-yaw)
		var heading=["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(to_gate.x,-to_gate.z)*4/PI),8)]
		tip.text="Goldsprint   •   Durch Tor %d / 3 laufen   •   %s %d m   •   %d s"%[race_stage+1,heading,ceil(to_gate.length()),ceil(race_time/10.0)]
	if page==2:tip.text="UDP 27844     /     Esc zum Schließen"
	if page==0:tip.text="Shift halten für maximalen Ausbau"
	if page==3:tip.text="Q   Handwerkzeug wechseln      X   Ein- und aussteigen"
	if message_time>0:tip.text=notice
	if state[0]>=100:tip.text="Geschafft! 100 Schichten abgebaut. Neue Runde unter Tab · Freunde."
	if not linked:tip.text="Verbinde …"
	if page==1:
		tip.text="Jede Schicht bringt 6 Punkte. Jeder Kristallkern bringt einen weiteren Punkt."
		upgrades.update_rows()
	visor.queue_redraw()
	if bench:bench.update_prices()
