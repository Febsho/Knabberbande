extends Node3D
# Session, shared rules and networking. The host owns money, cheese, loot and the cat.
# Guests own only their own mouse and ask the host for everything else.
const PORT=27844
const World=preload("res://Pantry.gd")
const HOPPER=World.HOPPER
const TRAP=World.TRAP
const SPAWN=Vector3(0,.2,57)
# name, bite radius, seconds per bite, price
const TOOLS=[
	["Zähne",1.2,.34,0],["Spitzhacke",1.5,.36,60],["Plüschhammer",1.85,.52,280],["Käsereibe",1.6,.26,1100],
	["Wirbelbohrer",1.85,.2,4200],["Kreissäge",2.2,.18,15000],["Sternengabel",2.7,.2,52000],
	["Bohrkart",2.9,.22,9000],["Butterquirl",3.3,.22,30000],["Krümelsauger",3.7,.21,85000],["Dreizack-Trike",4.2,.2,220000],["Plasmamobil",4.8,.18,600000]]
const TOOL_INFO=["Immer dabei und kostenlos.","Der Klassiker. Beißt spürbar tiefer.","Langsam, aber mit ordentlich Wumms.","Raspelt in rasendem Tempo.","Bohrt Tunnel wie Butter.","Sägt ganze Scheiben ab.","Sternenkraft für Feinschmecker.","Dein erstes Fahrzeug. Tunnel auf Knopfdruck.","Vier Schläger, null Bremsen.","Schlürft Käse im Vorbeifahren.","Drei Bohrer sind besser als einer.","Der Käse hat keine Chance."]
# name, effect, base price, price growth
const UPS=[
	["Großer Rucksack","Mehr Platz für Krümel",45,3.6],["Flinke Pfoten","Schneller laufen",90,3.4],["Beißkraft","Größere Bissen für alle",130,3.7],
	["Glücksbiss","Chance auf dreifache Krümel",160,3.6],["Kletterkrallen","Mehr Ausdauer beim Klettern",80,3.2],["Spürnase","Weiter schnüffeln, Katze früher hören",110,3.2]]
# name, bite radius, seconds, price, machine level caps at MAX_BOTS
const BOTS=[["Klappergebiss",1.0,2.8,320],["Reiben-Rover",1.3,2.6,2400],["Fondue-Topf",1.6,2.4,11000],["Gouda-Laser",1.9,2.0,42000],["Laibbohrer",2.4,1.8,150000]]
const MAX_BOTS=5
const QUOTA=.3
const HATS=["Kein Hut","Bauhelm","Kochmütze","Zylinder","Krone","Propellerkappe","Wikingerhelm","Partyhut","Pylon","Spiegelei","Zauberhut","Käseecke","Kopfente"]
const HAT_PRICE=[0,3,5,9,30,8,12,4,4,6,14,7,18]
const FURS=["Zimt","Nebel","Karamell","Vanille","Haselnuss","Schiefer","Toffee","Mandel"]
const PIEPS=["PIEP!","Quiek?!","Meins!","Käääse!","HILFE!","Hehehe","Hierher!","Autsch!"]

var factory=preload("res://Factory.gd").new()
var pantry=World.new()
var cheese=preload("res://Cheese.gd").new()
var loot=preload("res://Loot.gd").new()
var cat=preload("res://Cat.gd").new()
var fx=preload("res://Fx.gd").new()
var sfx=preload("res://Sfx.gd").new()
var hero=preload("res://Player.gd").new()
var hud=preload("res://Hud.gd").new()
var shop=preload("res://Shop.gd").new()
var icons=preload("res://Icons.gd").new()
var layer=CanvasLayer.new()

var s=fresh()
var players={}
var profiles={}
var packs={}
var carry={}
var stats={}
var tally={}
var ready_at={}
var special_at={}
var rigs={}
var bots={}
var bot_clock={}
var tool=0
var last_hand=0
var clock=0.0
var tick=0.0
var beat=0.0
var save_timer=0.0
var throw_lock=0.0
var sniff_wait=0.0
var hints=[]
var hint_time=0.0
var needle_hint=""
var playing=false
var played=false
var online=false
var guest=false
var linked=true
var autopilot=null
var notices=[]
var music
var path="user://knabberbande.save"
var opts_path="user://optionen.cfg"
var opts={"name":"Maus","fur":0,"hat":0,"sens":1.0,"vol":.8,"music":.6,"full":false,"ip":"127.0.0.1"}
var results=null

func fresh():
	return {"loaf":0,"seed":randi()%100000,"money":0.0,"gems":0,"tools":1,"ups":[0,0,0,0,0,0],"bots":[0,0,0,0,0],"hats":1,"trophies":0,"needle":false,"clean":false,"time":0.0}

func _ready():
	get_tree().auto_accept_quit=false
	load_opts()
	for n in [cheese,loot,cat,fx,hero]:n.set("g",self)
	for n in [pantry,cheese,fx,loot,sfx,hero,cat]:add_child(n)
	var env=Environment.new()
	pantry.build(env)
	$Camera.environment=env
	hero.cam.environment=env
	$Sun.rotation_degrees=Vector3(-47,-38,0)
	$Sun.light_color=Color("ffe2b0")
	$Sun.light_energy=1.15
	$Sun.shadow_enabled=true
	$Sun.directional_shadow_max_distance=130
	$Sun.shadow_blur=1.4
	var fill=DirectionalLight3D.new()
	add_child(fill)
	fill.rotation_degrees=Vector3(-22,140,0)
	fill.light_color=Color("8fb4ff")
	fill.light_energy=.28
	music=AudioStreamPlayer.new()
	music.stream=load("res://0.mp3")
	music.stream.loop=true
	add_child(music)
	add_child(layer)
	for n in [hud,shop]:n.g=self
	icons.g=self
	add_child(icons)
	layer.add_child(hud)
	layer.add_child(shop)
	apply_opts()
	if DisplayServer.get_name()!="headless":music.play()
	multiplayer.server_relay=false
	multiplayer.connected_to_server.connect(connected)
	multiplayer.connection_failed.connect(func():leave("Kein Host unter dieser Adresse gefunden."))
	multiplayer.server_disconnected.connect(func():leave("Verbindung zum Host verloren."))
	multiplayer.peer_disconnected.connect(drop_player)
	if not load_save():start_loaf()
	$Camera.make_current()
	var args=OS.get_cmdline_user_args()
	if "--host" in args:
		enter()
		host()
	elif "--join" in args:join(opts.ip)
	else:shop.show_title()

# ---------------------------------------------------------------- helpers

func me():return multiplayer.get_unique_id()
func sender():
	var id=multiplayer.get_remote_sender_id()
	return id if id else 1
func ask(method,args):
	if guest:
		if linked:callv("rpc_id",[1,StringName(method)]+args)
	else:callv(method,args)
func tell(id,method,args):
	if id==me():callv(method,args)
	else:callv("rpc_id",[id,StringName(method)]+args)
func can_advance():return s.needle and cheese.eaten()>=QUOTA
func value():return cheese.spec(s.loaf)[8]
func loaf_name():return cheese.spec(s.loaf)[4]
func capacity():return round(80*pow(1.62,s.ups[0]))
func special_time():return 5.0
func at_home(p):return p.z>54.5 and Vector2(p.x-World.HUB.x,p.z-World.HUB.z).length()<13.5
func at_scale(p):return Vector2(p.x-HOPPER.x,p.z-HOPPER.z).length()<7.0 and p.y<9
func carrying(id):return carry.get(id)
func lifted_by(id):
	for k in carry:if carry[k]==-id:return k
	return 0
func has_needle(id):
	var c=carry.get(id)
	return c!=null and c>=0 and c<loot.list.size() and loot.list[c].kind=="needle"
func burden():
	var c=carry.get(me())
	if c==null:return 1.0
	if c<0:return .8
	if not has_needle(me()):return .88
	var help=0
	for id in players:if id!=me() and players[id].p.distance_to(hero.pos())<6:help+=1
	return minf(1.0,.58+.16*help)
func seen(id):
	if not players.has(id):return false
	var u=players[id]
	return not at_home(u.p) and u.f&1>0 and not cheese.covered(u.p) and not u.f&16
func pname(id):return profiles.get(id,["Maus",0,0])[0]
func say(text,color="fff4dc"):
	notices.append([text,color,clock])
	if notices.size()>4:notices.pop_front()
func stat(id,key,amount=1):
	if not stats.has(id):stats[id]={"eat":0.0,"smack":0,"fly":0,"cat":0,"loot":0,"piep":0,"boom":0}
	stats[id][key]+=amount
func fmt(v):
	var units=["","K","M","Mrd","Bio","Brd"]
	var i=0
	while v>=(10000 if i==0 else 1000) and i<5:
		v/=1000.0
		i+=1
	return str(int(v)) if i==0 else ("%.1f "%v).replace(".",",")+units[i]

# ---------------------------------------------------------------- saving

func load_opts():
	var c=ConfigFile.new()
	if c.load(opts_path)==OK:
		for k in opts:
			var v=c.get_value("spiel",k,opts[k])
			if typeof(v)==typeof(opts[k]):opts[k]=v
	opts.fur=clampi(opts.fur,0,7)
	opts.hat=clampi(opts.hat,0,HATS.size()-1)

func save_opts():
	var c=ConfigFile.new()
	for k in opts:c.set_value("spiel",k,opts[k])
	c.save(opts_path)
	apply_opts()

func apply_opts():
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,opts.vol)))
	music.volume_db=linear_to_db(maxf(.0001,opts.music))-14
	if DisplayServer.get_name()!="headless":
		var mode=DisplayServer.WINDOW_MODE_FULLSCREEN if opts.full else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode()!=mode and (opts.full or DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN):DisplayServer.window_set_mode(mode)

func save():
	if guest or not played:return
	var out=loot.pack()
	for v in out:if v[2]==2:v[2]=1
	var f=FileAccess.open(path+".neu",FileAccess.WRITE)
	if not f:return
	f.store_var({"v":1,"s":s,"cheese":cheese.pack(),"loot":out,"pack":packs.get(1,0.0),"stats":stats.get(1,{})})
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".neu"),ProjectSettings.globalize_path(path))

func load_save():
	if not FileAccess.file_exists(path):return false
	var d=FileAccess.open(path,FileAccess.READ).get_var()
	if not d is Dictionary or d.get("v")!=1:return false
	s=fresh()
	s.merge(d.s,true)
	cheese.build(s.loaf,s.seed)
	if not cheese.unpack(d.cheese):return false
	loot.unpack(d.loot)
	packs={1:d.pack}
	if not d.stats.is_empty():stats={1:d.stats}
	pantry.trophies(s.trophies)
	return true

func new_game():
	s=fresh()
	packs.clear()
	stats.clear()
	tool=0
	last_hand=0
	start_loaf()

func start_loaf():
	cheese.build(s.loaf,s.seed)
	loot.scatter(s.loaf,s.seed)
	pantry.trophies(s.trophies)
	carry.clear()
	hints.clear()
	needle_hint=""

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:quit()

func quit():
	set_process(false)
	set_physics_process(false)
	playing=false
	save()
	music.stop()
	sfx.hush()
	if online:multiplayer.multiplayer_peer.close()
	cheese.finish()
	await get_tree().create_timer(.2).timeout
	get_tree().quit()

# ---------------------------------------------------------------- session

func enter():
	# Step from the title screen onto the table.
	playing=true
	played=true
	profiles[me()]=[opts.name,opts.fur,opts.hat]
	hero.place(SPAWN+Vector3((me()%7-3)*1.6 if me()>1 else 0.0,0,0))
	hero.cam.make_current()
	shop.hide_all()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	say("Willkommen in der Knabberbande, "+opts.name+"!","ffd84a")

func to_title():
	save()
	if online:
		leave()
		return
	playing=false
	for id in rigs.keys():drop_rig(id)
	players.clear()
	$Camera.make_current()
	shop.show_title()

func host():
	if online:return
	var peer=ENetMultiplayerPeer.new()
	if peer.create_server(PORT,7)!=OK:
		say("Port %d ist belegt."%PORT,"ff6a55")
		return
	multiplayer.multiplayer_peer=peer
	online=true
	print("Host bereit")
	say("Deine Tür steht offen. Freunde treten über deine IP bei.","8ee6b2")

func join(ip):
	if online:return
	var peer=ENetMultiplayerPeer.new()
	if peer.create_client(ip.strip_edges(),PORT)!=OK:
		say("Ungültige Adresse","ff6a55")
		return
	save()
	guest=true
	linked=false
	online=true
	players.clear()
	profiles.clear()
	multiplayer.multiplayer_peer=peer

func connected():
	hello.rpc_id(1,opts.name,opts.fur,opts.hat)

func leave(why=""):
	if not online:return
	online=false
	multiplayer.multiplayer_peer.close()
	save()
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	cheese.finish()
	if why!="":get_tree().root.set_meta("farewell",why)
	get_tree().reload_current_scene.call_deferred()

func drop_player(id):
	if profiles.has(id) and not guest:joined.rpc(id,false,pname(id))
	if carry.has(id) and not guest:release(id,Vector3.ZERO)
	for k in carry.keys():if carry[k]==-id:carry.erase(k)
	for d in [players,profiles,packs,tally,ready_at,special_at]:d.erase(id)
	drop_rig(id)
	if not guest and online:
		roster.rpc(profiles)
		grip.rpc(carry)

@rpc("any_peer","reliable")
func hello(n:String,fur:int,hat:int):
	if guest:return
	var id=sender()
	set_profile(id,n,fur,hat)
	world.rpc_id(id,s,cheese.pack(),loot.pack(),cat.state(),packs,carry,profiles)
	roster.rpc(profiles)
	joined.rpc(id,true,pname(id))

func set_profile(id,n,fur,hat):
	n=n.strip_edges().left(14)
	hat=clampi(hat,0,HATS.size()-1)
	if not s.hats&(1<<hat):hat=0
	profiles[id]=[n if n!="" else "Maus",clampi(fur,0,7),hat]

@rpc("any_peer","reliable")
func dress(n:String,fur:int,hat:int):
	if guest:return
	set_profile(sender(),n,fur,hat)
	if online:roster.rpc(profiles)

@rpc("authority","reliable")
func world(state,field,items,cat_state,p,c,who):
	s=state
	cheese.build(s.loaf,s.seed)
	cheese.unpack(field)
	loot.unpack(items)
	cat.apply(cat_state)
	packs=p
	carry=c
	profiles=who
	pantry.trophies(s.trophies)
	linked=true
	print("Verbunden")
	enter()

@rpc("authority","reliable")
func roster(who):profiles=who

@rpc("authority","call_local","reliable")
func joined(_id,yes,n):
	say(n+(" ist dabei!" if yes else " hat sich verkrümelt."),"8ee6b2" if yes else "ffb36b")
	sfx.play("squeak",null,1.2,-8)

@rpc("any_peer","unreliable_ordered")
func motion(p:Vector3,y:float,h:float,f:int,t:int):
	if guest or not p.is_finite() or not is_finite(y) or not is_finite(h):return
	var id=sender()
	if not profiles.has(id):return
	place_player(id,p.limit_length(260),y,h,f,t)

func place_player(id,p,y,h,f,t):
	if t<0 or t>=TOOLS.size() or not s.tools&(1<<t):t=0
	players[id]={"p":p,"y":y,"h":h,"f":f,"t":t}

@rpc("authority","unreliable_ordered")
func sync(who,items,p,state,cat_state):
	if not linked:return
	var fresh_ids={}
	for v in who:
		fresh_ids[v[0]]=true
		if v[0]!=me():players[v[0]]={"p":v[1],"y":v[2],"h":v[3],"f":v[4],"t":v[5]}
	for id in players.keys():if not fresh_ids.has(id) and id!=me():players.erase(id)
	loot.follow(items)
	packs=p
	s=state
	cat.apply(cat_state)

# ---------------------------------------------------------------- digging

@rpc("any_peer","reliable")
func dig(p:Vector3,big:bool):
	if guest or not p.is_finite():return
	var id=sender()
	if not players.has(id):return
	var u=players[id]
	if u.p.distance_to(p)>12 or clock<ready_at.get(id,0.0):return
	if big:
		if clock<special_at.get(id,0.0):return
		special_at[id]=clock+special_time()*.85
	else:ready_at[id]=clock+TOOLS[u.t][2]*.7
	var r=TOOLS[u.t][1]*(1+.07*s.ups[2])*(1.75 if big else 1.0)
	var crit=randf()<s.ups[3]*.07
	var gone=cheese.carve(p,r)
	var gain=minf(gone*(3 if crit else 1),maxf(0,capacity()-packs.get(id,0.0)))
	packs[id]=packs.get(id,0.0)+gain
	stat(id,"eat",gone)
	if online:crumbled.rpc(p,r)
	bitten.rpc(id,p,gain,gone,crit)
	loot.uncover(p,r)

@rpc("authority","reliable")
func crumbled(p,r):cheese.carve(p,r)

@rpc("authority","call_local","unreliable")
func bitten(id,p,gain,gone,crit):
	if id==me():
		if gone>.2:
			if gain<=0:
				hud.nudge_pack()
				sfx.play("full",null,1.0,-10)
			else:
				fx.suck(p,func():return hero.pos()+Vector3.UP*.45,clampi(int(gain*.4)+1,1,6),cheese.spec(s.loaf)[6])
				if crit:fx.text(p+Vector3.UP,"×3!","ff8fd0",1.3)
	elif gone>.2:
		fx.burst(p,cheese.spec(s.loaf)[6],6,6)
		sfx.play("bite",p,randf_range(.85,1.2),-4)

func bite_feedback(p,r,big):
	var c=cheese.spec(s.loaf)
	fx.burst(p,c[6],int(5+r*3)*(3 if big else 1),5+r*1.6,.2+r*.03)
	sfx.play("bite",null,randf_range(.9,1.25)*(1.15-r*.09),-9)
	if big:
		sfx.play("punch",null,.7,-4)
		fx.puff(p,c[6],12,1.5)

@rpc("authority","call_local","reliable")
func unearth(i):
	if i>=loot.list.size():return
	var it=loot.list[i]
	if it.mode!=loot.BURIED:return
	loot.set_mode(i,loot.LOOSE)
	var p=it.node.position
	cheese.carve(p,1.0)
	var treasure=it.kind=="needle"
	fx.burst(p,"ffe27a" if it.kind!="gem" else "8ff3ff",10,7,.18,1.5)
	if treasure:
		say("DIE GOLDENE NADEL! Schleppt sie zur Krümelwaage!","ffd84a")
		sfx.play("fanfare",null,1.0,-3)
		fx.wave(p,9)
	elif p.distance_to(hero.pos())<14:
		sfx.play("coin",p,.8,-6)
		if it.kind!="gem":say(loot.KINDS[it.kind][1]+" gefunden!")

@rpc("authority","call_local","reliable")
func gem_found(i,id):
	if i>=loot.list.size() or loot.list[i].mode!=loot.LOOSE:return
	loot.set_mode(i,loot.GONE)
	fx.text(loot.list[i].node.position,"+1 Kristall","8ff3ff")
	fx.burst(loot.list[i].node.position,"8ff3ff",12,7,.16,2)
	sfx.play("coin",loot.list[i].node.position,1.5,-4)
	if not guest:
		s.gems+=1
		stat(id,"loot")

# ---------------------------------------------------------------- carrying and chaos

func interact():
	var p=hero.pos()
	if lifted_by(me()):
		ask("wriggle",[])
		return
	if carry.has(me()):
		ask("toss",[Vector3(0,1,0)+hero.aim_dir()*2.0])
		return
	var i=loot.near(p+Vector3.UP,3.6)
	if i>=0:
		ask("grab",[i])
		return
	var pal=friend_near(p,3.2)
	if pal:
		ask("lift",[pal])
		return
	if at_home(p) or at_scale(p):shop.show_shop()

func friend_near(p,reach):
	var best=0
	for id in players:
		if id==me():continue
		var d=players[id].p.distance_to(p)
		if d<reach and not lifted_by(id):
			reach=d
			best=id
	return best

@rpc("authority","call_local","reliable")
func grip(c):
	carry=c.duplicate()

@rpc("any_peer","reliable")
func grab(i:int):
	if guest:return
	var id=sender()
	if not players.has(id) or carry.has(id) or lifted_by(id) or i<0 or i>=loot.list.size():return
	var it=loot.list[i]
	if it.mode!=loot.LOOSE or it.kind=="gem" or it.node.position.distance_to(players[id].p)>7:return
	carry[id]=i
	it.fuse=0.0
	picked.rpc(i,id)
	grip.rpc(carry)

@rpc("authority","call_local","reliable")
func picked(i,id):
	loot.set_mode(i,loot.HELD)
	sfx.play("pop",loot.list[i].node.position,.6,0)
	if rigs.has(id):rigs[id].anim.bump(3)

@rpc("any_peer","reliable")
func lift(who:int):
	if guest:return
	var id=sender()
	if not players.has(id) or not players.has(who) or id==who or carry.has(id) or lifted_by(id) or lifted_by(who) or players[id].p.distance_to(players[who].p)>5:return
	if carry.has(who):release(who,Vector3.UP*3)
	carry[id]=-who
	grip.rpc(carry)
	chirp.rpc(who,4)

@rpc("any_peer","reliable")
func wriggle():
	if guest:return
	var id=sender()
	var by=lifted_by(id)
	if not by:return
	carry.erase(by)
	grip.rpc(carry)
	tell(id,"flung",[Vector3(randf_range(-5,5),10,randf_range(-5,5)),.25])

@rpc("any_peer","reliable")
func toss(v:Vector3):
	if guest or not v.is_finite():return
	release(sender(),v.limit_length(34))

func release(id,v):
	if not carry.has(id) or not players.has(id):return
	var c=carry[id]
	carry.erase(id)
	grip.rpc(carry)
	var flat=Vector3(v.x,0,v.z)
	if c<0:
		tell(-c,"flung",[v*1.15+Vector3.UP*2,1.3])
		stat(-c,"fly")
		return
	var it=loot.list[c]
	var from=players[id].p+Vector3.UP*2.7+(flat.normalized()*1.1 if flat.length()>.5 else Vector3.ZERO)
	if cheese.solid(from):from=players[id].p+Vector3.UP*1.5
	it.thrown=id
	if it.kind=="bomb" and v.length()>9:it.fuse=1.9
	dropped.rpc(c,from,it.fuse)
	it.node.linear_velocity=v
	it.node.angular_velocity=Vector3(randf_range(-6,6),randf_range(-6,6),randf_range(-6,6)) if v.length()>9 else Vector3.ZERO

@rpc("authority","call_local","reliable")
func dropped(i,p,fuse):
	loot.list[i].node.position=p
	loot.list[i].goal=p
	loot.list[i].fuse=fuse
	loot.set_mode(i,loot.LOOSE)
	sfx.play("whoosh",p,1.2,-4)

@rpc("authority","reliable")
func flung(v,time):hero.fling(v,time)

@rpc("any_peer","reliable")
func smack(dir:Vector3):
	if guest or not dir.is_finite():return
	var id=sender()
	if not players.has(id) or clock<ready_at.get(-id,0.0):return
	ready_at[-id]=clock+.55
	dir=Vector3(dir.x,0,dir.z).normalized()
	var p=players[id].p
	var best=0
	var reach=4.6
	for k in players:
		if k==id:continue
		var d=players[k].p-p
		if d.length()<reach and (d.length()<1.2 or d.normalized().dot(dir)>.35):
			reach=d.length()
			best=k
	if best:
		var up=8.5
		if carry.has(best):release(best,dir*8+Vector3.UP*7)
		if lifted_by(best):
			carry.erase(lifted_by(best))
			grip.rpc(carry)
		tell(best,"flung",[dir*17+Vector3.UP*up,1.1])
		stat(id,"smack")
		stat(best,"fly")
	for it in loot.list:
		if it.mode==loot.LOOSE and it.kind!="gem" and it.node.position.distance_to(p+dir*1.6+Vector3.UP)<3:
			it.node.sleeping=false
			it.node.linear_velocity=dir*20+Vector3.UP*7
			it.thrown=id
			if it.kind=="bomb" and it.fuse<=0:
				it.fuse=1.5
				dropped.rpc(loot.list.find(it),it.node.position,1.5)
	punched.rpc(id,best)

@rpc("authority","call_local","reliable")
func punched(id,hit):
	if rigs.has(id):rigs[id].punch=.36
	if id==me():hero.shake=maxf(hero.shake,.3)
	if hit and players.has(hit):
		var at=players[hit].p+Vector3.UP*1.4
		fx.burst(at,"ffe14a",10,9,.2,1.2)
		fx.text(at+Vector3.UP,["BOING!","ZACK!","BONK!","PLOPP!"][randi()%4],"ff8a6a",1.3)
		sfx.play("punch",at,randf_range(.85,1.15),3)
	else:sfx.play("whoosh",players[id].p if players.has(id) else null,1.4,-6)

func launch():
	if hero.tumble>0:return
	var goal=Vector3(0,cheese.H+1,0)+Vector3(randf_range(-3,3),0,randf_range(-3,3))
	var from=hero.pos()
	var t=1.75
	hero.fling((goal-from)/t+Vector3.UP*hero.GRAVITY*t*.5,1.75)
	ask("trapped",[])

@rpc("any_peer","reliable")
func trapped():
	if guest:return
	stat(sender(),"fly")
	snap.rpc()

@rpc("authority","call_local","reliable")
func snap():
	sfx.play("boing",TRAP,.7,5)
	sfx.play("punch",TRAP,.6,3)
	fx.puff(TRAP+Vector3.UP)
	var arm=pantry.trap_arm
	arm.rotation.x=-2.4
	create_tween().tween_property(arm,"rotation:x",0.0,1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

@rpc("any_peer","reliable")
func piep(i:int):
	if not guest:chirp.rpc(sender(),clampi(i,0,PIEPS.size()-1))

@rpc("authority","call_local","reliable")
func chirp(id,i):
	if not players.has(id):return
	stat(id,"piep")
	fx.text(players[id].p+Vector3.UP*3.6,PIEPS[i],"ffffff",1.4)
	sfx.play("squeak",players[id].p,randf_range(.8,1.5),2)
	if rigs.has(id):rigs[id].anim.bump(4)

@rpc("any_peer","reliable")
func fell():
	if guest:return
	var id=sender()
	stat(id,"fly")
	packs[id]=packs.get(id,0.0)*.5
	if carry.has(id):release(id,Vector3.ZERO)

@rpc("authority","call_local","reliable")
func slam(p):cat.slam_at(p)

func slam_landed(p):
	hero.shake=maxf(hero.shake,clampf(1.3-hero.pos().distance_to(p)*.014,.2,1.2))
	fx.puff(p,"ffe9c8",18,2.4)
	fx.wave(p+Vector3.UP*.3,8)
	sfx.play("boom",p,.9,5)
	# The paw hurts only the mice below it, and it cracks the cheese wide open.
	var mine=hero.pos()
	if playing and Vector2(mine.x-p.x,mine.z-p.z).length()<5.2 and absf(mine.y-p.y)<7 and not at_home(mine) and not cheese.covered(mine):
		var out=Vector3(mine.x-p.x,0,mine.z-p.z).normalized()
		hero.fling(out*20+Vector3.UP*15,2.0)
		say("Platt gemacht! Die Hälfte deiner Krümel ist futsch.","ff6a55")
		ask("squashed",[])
	if not guest:
		var gone=cheese.carve(p,3.4)
		if online:crumbled.rpc(p,3.4)
		if gone>1:fx.burst(p,cheese.spec(s.loaf)[6],30,14,.4)
		loot.uncover(p,3.4)

@rpc("any_peer","reliable")
func squashed():
	if guest:return
	var id=sender()
	stat(id,"cat")
	stat(id,"fly")
	packs[id]=packs.get(id,0.0)*.5
	if carry.has(id):release(id,Vector3.UP*9)

@rpc("authority","call_local","reliable")
func explode(i,p):
	if i>=loot.list.size() or loot.list[i].mode==loot.GONE:return
	loot.set_mode(i,loot.GONE)
	fx.burst(p,"ff8a2a",36,17,.45,1.6)
	fx.burst(p,"ffe14a",24,12,.35,2)
	fx.puff(p,"5b4a4a",16,3)
	fx.wave(p,11,"ffb04a")
	sfx.play("boom",p,1.2,7)
	hero.shake=maxf(hero.shake,clampf(1.4-hero.pos().distance_to(p)*.03,0,1.3))
	var d=hero.pos()+Vector3.UP-p
	if playing and d.length()<9 and not at_home(hero.pos()):hero.fling(d.normalized()*(24-d.length())+Vector3.UP*9,1.6)
	if guest:return
	var gone=cheese.carve(p,5.4)
	if online:crumbled.rpc(p,5.4)
	loot.uncover(p,5.4)
	for id in players:if players[id].p.distance_to(p)<9:stat(id,"fly")
	if loot.list[i].thrown:stat(loot.list[i].thrown,"boom")
	if gone>1:
		var cash=gone*value()*.6
		s.money+=cash
		say_all.rpc("KAWUMM!  +%s Krümel"%fmt(cash),"ffb04a")
	for it in loot.list:
		if it.mode==loot.LOOSE and it.node.position.distance_to(p)<9:
			it.node.sleeping=false
			it.node.linear_velocity=(it.node.position-p).normalized()*13+Vector3.UP*8

@rpc("authority","call_local","reliable")
func say_all(t,c):say(t,c)

# ---------------------------------------------------------------- trade

@rpc("authority","call_local","reliable")
func sold(i,_by):
	if i>=loot.list.size() or loot.list[i].mode==loot.GONE:return
	var it=loot.list[i]
	loot.set_mode(i,loot.GONE)
	var cash=loot.worth(it.kind)
	var at=HOPPER+Vector3.UP*7
	fx.text(at,"+"+fmt(cash),"ffd84a",2)
	fx.burst(HOPPER+Vector3.UP*5,"ffd84a",24,11,.25,.8)
	sfx.play("coin",HOPPER,.8,3)
	if it.kind=="needle":
		s.needle=true
		s.trophies+=1
		pantry.trophies(s.trophies)
		fx.confetti(at)
		sfx.play("fanfare",null,1,0)
		say("Nadel geborgen!","ffd84a")
	else:say("%s verkauft"%loot.KINDS[it.kind][1],"ffd84a")
	if guest:return
	s.money+=cash
	for id in carry.keys():
		if carry[id]==i:
			carry.erase(id)
			stat(id,"loot")
			grip.rpc(carry)
	save()

@rpc("authority","call_local","reliable")
func paid(id,cash):
	sfx.play("coin",HOPPER,1.0,3)
	fx.text(HOPPER+Vector3.UP*7,"+"+fmt(cash),"ffd84a",1.8)
	fx.burst(HOPPER+Vector3.UP*5,"ffd84a",14,8,.2,.6)
	if id==me():hud.pop_money()

func tool_price(i):return TOOLS[i][3]
func up_price(i):return ceilf(UPS[i][2]*pow(UPS[i][3],s.ups[i]))
func bot_price(i):return ceilf(BOTS[i][3]*pow(1.75,s.bots[i]))
func bomb_price():return ceilf(35*value())

func can_buy(kind,i):
	match kind:
		"tool":return i>0 and i<TOOLS.size() and not s.tools&(1<<i) and s.money>=tool_price(i)
		"up":return i>=0 and i<6 and s.ups[i]<5 and s.money>=up_price(i)
		"bot":return i>=0 and i<5 and s.bots[i]<MAX_BOTS and s.money>=bot_price(i)
		"hat":return i>0 and i<HATS.size() and not s.hats&(1<<i) and s.gems>=HAT_PRICE[i]
		"bomb":return s.money>=bomb_price()
	return false

@rpc("any_peer","reliable")
func buy(kind:String,i:int):
	if guest or not can_buy(kind,i):return
	var id=sender()
	if not players.has(id):return
	var what=""
	match kind:
		"tool":
			s.money-=tool_price(i)
			s.tools|=1<<i
			what=TOOLS[i][0]
			tell(id,"take_tool",[i])
		"up":
			s.money-=up_price(i)
			s.ups[i]+=1
			what="%s Stufe %d"%[UPS[i][0],s.ups[i]]
		"bot":
			s.money-=bot_price(i)
			s.bots[i]+=1
			what=BOTS[i][0]
		"hat":
			s.gems-=HAT_PRICE[i]
			s.hats|=1<<i
			what=HATS[i]
			tell(id,"wear",[i])
		"bomb":
			s.money-=bomb_price()
			what="Chilibombe"
			put.rpc("bomb",SPAWN+Vector3(randf_range(-3,3),3,-1))
	bought.rpc(pname(id),what)
	save()

@rpc("authority","call_local","reliable")
func put(kind,p):loot.add(kind,p)

@rpc("authority","call_local","reliable")
func bought(who,what):
	sfx.play("buy",null,1,-4)
	say("%s: %s!"%[who,what] if players.size()>1 else what+"!","8ee6b2")

@rpc("authority","reliable")
func take_tool(i):
	s.tools|=1<<i
	if i>=7 and tool<7:last_hand=tool
	tool=i

@rpc("authority","reliable")
func wear(i):
	s.hats|=1<<i
	opts.hat=i
	save_opts()
	ask("dress",[opts.name,opts.fur,opts.hat])

func choose_tool(i):
	if i<7 and s.tools&(1<<i):
		if tool!=i:sfx.play("click",null,1.2,-10)
		tool=i

func cycle(step):
	if tool>=7:return
	for j in 7:
		tool=posmod(tool+step,7)
		if s.tools&(1<<tool):break
	sfx.play("click",null,1.2,-12)

func toggle_ride():
	if tool>=7:
		tool=last_hand if s.tools&(1<<last_hand) else 0
		return
	for i in range(11,6,-1):
		if s.tools&(1<<i):
			if carry.has(me()):return
			last_hand=tool
			tool=i
			sfx.play("boing",null,.6,-8)
			fx.puff(hero.pos())
			return
	say("Fahrzeuge gibt es im Mäusebau.")

func sniff():
	if sniff_wait>0 or hero.tumble>0:return
	sniff_wait=maxf(2.5,6.0-s.ups[5]*.6)
	sfx.play("sniff",null,randf_range(.9,1.1),-3)
	hints.clear()
	hint_time=3.5
	var p=hero.pos()+Vector3.UP
	var reach=11.0+s.ups[5]*5
	for i in loot.list.size():
		var it=loot.list[i]
		if it.kind=="needle" and it.mode in [loot.BURIED,loot.LOOSE]:
			var d=it.node.position.distance_to(p)
			var warm=d/maxf(14.0,cheese.R)
			needle_hint="Nadel: "+("KOCHEND HEISS!" if d<6 else ("heiß!" if warm<.45 else ("warm" if warm<.8 else ("lauwarm" if warm<1.25 else "eiskalt"))))
			if d<reach*.55:hints.append(i)
		elif it.mode==loot.BURIED and it.node.position.distance_to(p)<reach:hints.append(i)
	if s.needle:needle_hint=""

@rpc("any_peer","reliable")
func next_loaf():
	if guest or not can_advance():return
	# Nobody loses crumbs in transit.
	for id in packs:s.money+=packs[id]*value()
	packs.clear()
	for id in carry.keys():release(id,Vector3.ZERO)
	var sheet=awards()
	var done=[loaf_name(),cheese.eaten(),s.time,sheet]
	s.loaf+=1
	s.seed=randi()%100000
	s.needle=false
	s.clean=false
	s.time=0.0
	stats.clear()
	arrive.rpc(s,done)
	save()

@rpc("authority","call_local","reliable")
func arrive(state,done):
	s=state
	start_loaf()
	bot_clock.clear()
	if playing and not at_home(hero.pos()):hero.place(SPAWN)
	sfx.play("fanfare",null,1.1,-2)
	shop.show_results(done)

func awards():
	var defs=[["eat","Größter Vielfraß","%d Einheiten Käse verputzt"],["cat","Katzenspielzeug","%d Mal plattgemacht"],["smack","Raufbold","%d Mäuse verkloppt"],["fly","Flugmaus des Tages","%d Mal durch die Luft geflogen"],["boom","Sprengmeister","%d Bomben gezündet"],["loot","Schatzmaus","%d Fundstücke geborgen"],["piep","Quasselstrippe","%d Mal gepiepst"]]
	var out=[]
	for d in defs:
		var best=0.0
		var who=0
		for id in stats:
			if stats[id][d[0]]>best and profiles.has(id):
				best=stats[id][d[0]]
				who=id
		if who:out.append([pname(who),profiles[who][1],profiles[who][2],d[1],d[2]%int(best)])
	return out.slice(0,5)

# ---------------------------------------------------------------- frame

func _physics_process(dt):
	if guest or not playing:return
	loot.host_tick(dt)

func host_step(dt):
	s.time+=dt
	cat.host_tick(dt)
	for id in players:
		var load_now=packs.get(id,0.0)
		if load_now>0 and at_scale(players[id].p):
			var part=minf(load_now,maxf(capacity()*.14,4))
			packs[id]=load_now-part
			var cash=part*value()
			s.money+=cash
			tally[id]=tally.get(id,0.0)+cash
			pour.rpc(id)
			if packs[id]<=.01:
				packs[id]=0.0
				paid.rpc(id,tally[id])
				tally[id]=0.0
				save()
	run_bots(dt)
	if not s.clean and cheese.eaten()>.94:
		s.clean=true
		var bonus=cheese.total*value()*.35
		s.money+=bonus
		polished.rpc(bonus)

@rpc("authority","call_local","unreliable")
func pour(id):
	if players.has(id):fx.suck(players[id].p+Vector3.UP*1.8,func():return HOPPER+Vector3.UP*5.2,3,cheese.spec(s.loaf)[6])

@rpc("authority","call_local","reliable")
func polished(bonus):
	s.clean=true
	cheese.field.fill(0)
	cheese.left=0
	cheese.mark_all()
	for i in loot.list.size():if loot.list[i].mode==loot.BURIED:loot.set_mode(i,loot.LOOSE)
	fx.confetti(Vector3(0,8,0))
	sfx.play("fanfare",null,1.2,0)
	say("RATZEPUTZ! Der ganze Laib ist weg.  +%s"%fmt(bonus),"ffd84a")

func run_bots(dt):
	for i in 5:
		for u in s.bots[i]:
			var key=i*8+u
			bot_clock[key]=bot_clock.get(key,randf()*BOTS[i][2])-dt
			if bot_clock[key]>0:continue
			bot_clock[key]=BOTS[i][2]
			var a=i*2.4+u*1.3+s.time*.045
			var dir=Vector3(sin(a),0,cos(a))
			var hit=null
			for tries in 3:
				hit=cheese.ray(dir*(cheese.R*1.45+3)+Vector3.UP*randf_range(.6,cheese.H-.8),-dir,cheese.R*2.9)
				if hit!=null:break
			if hit==null:continue
			var gone=cheese.carve(hit-dir*.3,BOTS[i][1])
			if online:crumbled.rpc(hit-dir*.3,BOTS[i][1])
			s.money+=gone*value()
			bot_bite.rpc(key,hit)
			loot.uncover(hit,BOTS[i][1])

@rpc("authority","call_local","unreliable")
func bot_bite(key,p):
	if bots.has(key):
		bots[key].goal=p
		bots[key].chomp=1.0
	fx.burst(p,cheese.spec(s.loaf)[6],5,5)
	sfx.play("bite",p,1.4,-14)

func show_bots(dt):
	for i in 5:
		for u in s.bots[i]:
			var key=i*8+u
			if not bots.has(key):
				var n=factory.asset(self,"Bot"+str(i))
				n.scale=Vector3.ONE*(.75+i*.08)
				n.position=World.HUB+Vector3(0,1,-12)
				bots[key]={"node":n,"goal":Vector3(sin(key),0,cos(key))*(cheese.R+4),"chomp":0.0}
			var b=bots[key]
			var out=Vector3(b.goal.x,0,b.goal.z).normalized()
			var want=b.goal+out*2.0
			want.y=maxf(.85,b.goal.y-.3) if i==2 or b.goal.y>2.5 else .75
			b.chomp=maxf(0,b.chomp-dt*3)
			b.node.position=b.node.position.lerp(want-out*b.chomp*.9+Vector3.UP*.1*sin(clock*14+key),1-exp(-dt*2.6))
			b.node.rotation.y=lerp_angle(b.node.rotation.y,atan2(-out.x,-out.z),1-exp(-dt*5))
	for key in bots.keys():
		if key%8>=s.bots[key/8]:
			bots[key].node.queue_free()
			bots.erase(key)

func _process(dt):
	clock+=dt
	throw_lock-=dt
	sniff_wait-=dt
	hint_time-=dt
	var spin=dt*13
	for n in get_tree().get_nodes_in_group("RotorZ"):n.rotate_z(spin)
	for n in get_tree().get_nodes_in_group("RotorX"):n.rotate_x(spin)
	for n in get_tree().get_nodes_in_group("RotorY"):n.rotate_y(spin)
	for n in get_tree().get_nodes_in_group("Jaw"):n.rotation.x=absf(sin(clock*9))*.3
	show_bots(dt)
	pantry.dial.rotation.z=lerpf(pantry.dial.rotation.z,-1.9+3.8*clampf(log(1+s.money)/14.0,0,1)+.05*sin(clock*3),dt*4)
	if not playing:
		title_camera()
		return
	var id=me()
	if linked:
		var f=int(hero.moving)|int(hero.biting)<<1|int(hero.body.is_on_floor() and hero.tumble<=0)<<2|int(hero.climbing)<<3|int(hero.tumble>0)<<4|int(hero.dance)<<5
		if not s.tools&(1<<tool):tool=0
		players[id]={"p":hero.pos(),"y":hero.facing,"h":hero.pitch,"f":f,"t":tool}
		if not profiles.has(id):profiles[id]=[opts.name,opts.fur,opts.hat]
	beat+=dt
	if beat>=.07:
		beat=fmod(beat,.07)
		if guest and linked:
			var u=players[id]
			motion.rpc_id(1,u.p,u.y,u.h,u.f,u.t)
		elif online:
			var who=[]
			for k in players:
				var u=players[k]
				who.append([k,u.p,u.y,u.h,u.f,u.t])
			sync.rpc(who,loot.moving(),packs,s,cat.state())
	if not guest:
		tick+=dt
		while tick>=.1:
			tick-=.1
			host_step(.1)
		save_timer+=dt
		if save_timer>30:
			save_timer=0
			save()
	animate(dt)

func title_camera():
	var a=clock*.07+.6
	var r=cheese.R+34
	$Camera.position=Vector3(sin(a)*r,cheese.H+9+3*sin(clock*.2),cos(a)*r)
	$Camera.look_at(Vector3(0,cheese.H*.42,0)-$Camera.global_basis.x*9)

func drop_rig(id):
	if rigs.has(id):
		rigs[id].node.queue_free()
		rigs.erase(id)

func rig_hit(id):if rigs.has(id):rigs[id].anim.hit()

func make_rig(id):
	var look=profiles.get(id,["Maus",0,0])
	var node=Node3D.new()
	add_child(node)
	node.position=players[id].p
	var body=Node3D.new()
	node.add_child(body)
	var mouse=factory.asset(body,"Mouse"+str(look[1]))
	mouse.scale=Vector3.ONE*.68
	var anim=preload("res://MouseRig.gd").new()
	anim.bind(mouse)
	var pack=factory.asset(anim.hip,"Pack",Vector3(0,.95,-.78))
	var heap=factory.asset(pack,"Heap",Vector3(0,.42,.02))
	var glove=factory.asset(node,"Glove")
	glove.hide()
	if look[2]:factory.hat(anim.head,look[2])
	var tag=pantry.label(node,look[0],Vector3(0,2.9,0))
	tag.pixel_size=.0075
	tag.visible=id!=me()
	rigs[id]={"node":node,"body":body,"mouse":mouse,"anim":anim,"pack":pack,"heap":heap,"glove":glove,"tag":tag,"look":look.duplicate(),"tool":-1,"punch":0.0,"spin":0.0}
	anim.step_cb=func():
		if players.has(id) and node.position.distance_to(hero.pos())<30:sfx.play("pop",node.position,randf_range(.35,.5),-20)

func animate(dt):
	for id in rigs.keys():
		if not players.has(id) or rigs[id].look!=profiles.get(id,rigs[id].look):drop_rig(id)
	for id in players:
		if not rigs.has(id):make_rig(id)
		var r=rigs[id]
		var u=players[id]
		var own=id==me()
		var node=r.node
		if own or node.position.distance_to(u.p)>14:node.position=u.p
		else:node.position=node.position.lerp(u.p,1-exp(-dt*13))
		var carrier=lifted_by(id)
		if carrier and rigs.has(carrier):node.position=rigs[carrier].node.position+Vector3.UP*2.25
		node.rotation.y=lerp_angle(node.rotation.y,u.y,1-exp(-dt*18))
		if r.tool!=u.t:
			r.tool=u.t
			for k in ["Kart"]:
				if node.has_node(k):
					var old=node.get_node(k)
					node.remove_child(old)
					old.queue_free()
			var hand=r.anim.part["PawR"].get_node_or_null("Hand")
			if hand:
				hand.get_parent().remove_child(hand)
				hand.queue_free()
			if u.t>=7:factory.vehicle(node,u.t-7)
			elif u.t:factory.gear(r.anim.part["PawR"],u.t)
			r.anim.bump(3)
		var riding=u.t>=7
		var tumble=u.f&16>0 or carrier!=0
		var speed=(node.position-r.anim.last_pos).length()/maxf(dt,.001) if u.f&1 else 0.0
		r.anim.update(dt,{"speed":minf(speed,18),"grounded":u.f&4>0 or carrier!=0,"biting":u.f&2>0 and not riding,"climbing":u.f&8>0,"tumble":tumble,"dance":u.f&32>0,"carry":carry.has(id),"driving":riding,"holding":u.t>0 and not riding and not carry.has(id),"pitch":u.h,"cower":cat.phase==cat.WATCH and not at_home(u.p) and not riding},node.position,node.rotation.y)
		# Tumbling mice spin around their belly.
		if tumble and not carrier:
			r.spin+=dt*11
			r.body.transform=Transform3D(Basis(Vector3.RIGHT,r.spin)*Basis(Vector3.BACK,r.spin*.4),Vector3.ZERO)
			r.body.position=Vector3.UP*1.1-r.body.basis*Vector3.UP*1.1
		else:
			r.spin=0
			r.body.position=r.body.position.lerp(Vector3.UP*(1.0 if riding else 0.0),1-exp(-dt*14))
			r.body.quaternion=r.body.quaternion.slerp(Quaternion(Vector3.RIGHT,-PI*.5 if carrier else 0.0),1-exp(-dt*12)).normalized()
		if riding:
			var kart=node.get_node("Kart")
			kart.rotation=Vector3(.03*sin(clock*31) if u.f&2 else 0.0,0,.02*sin(clock*17) if u.f&1 else 0.0)
			for w in kart.find_children("Tire*","MeshInstance3D",true,false):if u.f&1:w.rotate_x(dt*14)
		# The backpack swells with every bite.
		var fill=clampf(packs.get(id,0.0)/capacity(),0,1)
		r.pack.scale=r.pack.scale.lerp(Vector3(.8+.35*fill,.8+.45*fill,.8+.6*fill)*(1+.08*s.ups[0]),1-exp(-dt*9))
		r.heap.visible=fill>.12
		r.heap.scale=Vector3.ONE*(.5+1.0*fill)
		r.punch=maxf(0,r.punch-dt)
		r.glove.visible=r.punch>0
		if r.punch>0:
			var reach=sin((.36-r.punch)/.36*PI)
			r.glove.position=Vector3(.2,1.5,.6+2.6*reach)
			r.glove.scale=Vector3.ONE*(.7+.6*reach)
		node.visible=not own or hero.outside_view() or r.punch>0
		if own:r.body.visible=hero.outside_view() and hero.zoom>1.3
		if carry.has(id) and carry[id]>=0 and carry[id]<loot.list.size():
			var it=loot.list[carry[id]]
			var long=it.kind in ["needle","spoon"]
			var up=2.25+.06*sin(clock*9)
			if own and not hero.outside_view():
				it.node.position=hero.cam.global_position+Vector3.UP*(.72 if not long else .5)-hero.cam.global_basis.z*(1.7 if not long else 1.1)
				if long:it.node.position=node.position+Vector3.UP*2.1-Vector3(sin(node.rotation.y+PI),0,cos(node.rotation.y+PI))*.6
			else:it.node.position=node.position+Vector3.UP*up
			it.node.rotation=Vector3(PI*.5 if long else 0.0,node.rotation.y+(0.0 if long else 0.3),0)

func objective():
	if hero.tumble>0:return "Huiiii!"
	var c=carry.get(me())
	if has_needle(me()):return "Schlepp die Nadel zur Krümelwaage!"
	if c!=null and c>=0 and loot.list[c].kind=="bomb":return "Wirf die Chilibombe auf den Käse!"
	if c!=null and c<0:return "Linksklick wirft deinen Freund."
	if c!=null:return "Ab damit zur Krümelwaage!"
	if can_advance():return "Weiterknabbern oder im Mäusebau den nächsten Laib holen."
	for it in loot.list:if it.kind=="needle" and it.mode in [loot.LOOSE,loot.HELD]:return "Die Nadel liegt frei! Bringt sie zur Krümelwaage."
	if packs.get(me(),0.0)>=capacity()-.5:return "Rucksack voll! Leere ihn an der Krümelwaage."
	if s.tools==1:
		if s.money>=TOOLS[1][3]:return "Kauf im Mäusebau die Spitzhacke."
		if packs.get(me(),0.0)<30:return "Lauf zum Käse und knabber dich hinein."
		return "Bring deine Krümel zur Krümelwaage."
	if s.needle:return "Verputzt noch %d %% für den nächsten Laib."%ceili((QUOTA-cheese.eaten())*100/.94)
	return "Findet die goldene Nadel im Käse."
