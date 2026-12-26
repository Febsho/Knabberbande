extends SceneTree
# Stages the current game for screenshots. Started by render.sh, one process per scene group.
var m
var out=""

func shot(n):
	# Rendering is off while the scene plays. This needs --fixed-fps and no GPU particles.
	RenderingServer.render_loop_enabled=true
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+"/"+n+".png")
	RenderingServer.render_loop_enabled=false

func run(n):for i in n:await process_frame

func icons():
	RenderingServer.render_loop_enabled=true
	root.disable_3d=true
	while not m.icons.queue.is_empty() or m.icons.state:await process_frame
	await run(3)
	root.disable_3d=false
	RenderingServer.render_loop_enabled=false

func pal(id,name,fur,hat,p,y,f=4,t=0):
	m.profiles[id]=[name,fur,hat]
	m.players[id]={"p":p,"y":y,"h":0.0,"f":f,"t":t}

func still():m.autopilot={"wish":Vector3.ZERO,"climb":false,"bite":false}

func view(at,to):
	m.get_node("Camera").position=at
	m.get_node("Camera").look_at(to)
	m.get_node("Camera").make_current()

func _initialize():
	var args=OS.get_cmdline_user_args()
	out=args[0]
	m=load("res://Main.tscn").instantiate()
	m.path="user://studio-%s.save"%args[1]
	m.opts_path="user://studio-%s.cfg"%args[1]
	root.add_child(m)
	await run(2)
	RenderingServer.render_loop_enabled=false
	await call(args[1])
	m.played=false
	m.cheese.finish()
	quit()

func title():
	m.s.loaf=1
	m.start_loaf()
	await icons()
	await shot("Titel")

func graben():
	m.s.loaf=1
	m.s.tools=7
	m.s.ups[0]=2
	m.start_loaf()
	m.enter()
	await icons()
	m.tool=1
	m.hero.place(Vector3(0,.2,28),0)
	m.hero.pitch=-.05
	m.autopilot={"wish":Vector3.FORWARD,"climb":false,"bite":true}
	await run(420)
	await shot("Tunnel")
	m.hero.yaw=.9
	await run(60)
	m.sniff()
	await run(8)
	await shot("Schnueffeln")
	m.hero.third=true
	still()
	m.hero.place(Vector3(-9,.2,24),.35)
	pal(2,"Fips",1,5,Vector3(-6,0,19),2.8,2|4,2)
	pal(3,"Krümel",6,6,Vector3(-13,0,20),2.9,2|4,0)
	await run(50)
	await shot("Bande")

func katze():
	m.s.tools=3
	m.s.loaf=3
	m.start_loaf()
	m.enter()
	await icons()
	m.hero.third=true
	still()
	m.hero.place(Vector3(3,.2,34),0)
	m.hero.pitch=.02
	m.cat.enter(1)
	m.cat.left=.5
	m.cat.heading=PI+.42
	pal(2,"Fips",1,8,Vector3(-3,0,27),0,4)
	await run(260)
	m.autopilot.wish=Vector3.RIGHT*.2
	m.slam(m.hero.pos()+Vector3(-9,0,-12))
	await run(74)
	await shot("Katze")

func freunde():
	m.enter()
	await icons()
	still()
	m.hero.place(Vector3(0,.2,40))
	m.shop.hide_all()
	pal(2,"Fips",1,5,Vector3(-2.2,0,49),PI*.95,4|32)
	pal(3,"Krümel",3,10,Vector3(.6,0,48.6),PI,4)
	pal(4,"Rosi",5,7,Vector3(.6,2,48.6),PI,4)
	pal(5,"Bert",2,12,Vector3(3.2,0,49.2),PI*1.05,4|32)
	pal(6,"Odin",7,6,Vector3(6.2,2.5,48),PI*.8,16)
	m.carry={3:-4}
	m.hud.hide()
	m.hud.set_process(false)
	await run(47)
	view(Vector3(1.6,3.4,37.5),Vector3(1.6,2.4,50))
	await run(3)
	await shot("Freunde")
	view(Vector3(-2,9,30),Vector3(1,3,60))
	await shot("Maeusebau")

func laden():
	m.enter()
	m.s.money=5000.0
	m.s.gems=9
	m.s.tools=7
	m.s.ups[0]=2
	m.s.bots[0]=2
	await icons()
	for v in [[0,"Werkzeug"],[1,"Fahrzeuge"],[2,"Talente"],[3,"Maschinen"],[4,"Garderobe"],[5,"Laib"]]:
		m.shop.show_shop(v[0])
		await run(20)
		await shot(v[1])

func laibe():
	m.enter()
	m.hud.hide()
	m.hud.set_process(false)
	still()
	m.hero.place(Vector3(0,.2,60))
	for i in [4,5]:
		m.s.loaf=i
		m.start_loaf()
		if i==5:
			m.s.bots=[2,2,2,1,1]
			for j in 5:m.cheese.carve(Vector3(5+j*2,3,37-j*3),4.5)
		while m.cheese.busy():await process_frame
		await run(200 if i==5 else 3)
		var r=m.cheese.R
		view(Vector3(r*.9,m.cheese.H+7,r*1.9+8),Vector3(0,m.cheese.H*.4,0))
		await shot("Laib%d"%(i+1))

func fahrt():
	m.s.loaf=5
	m.s.tools=4095
	m.s.ups[0]=5
	m.start_loaf()
	m.enter()
	await icons()
	m.tool=7
	m.hero.place(Vector3(0,.2,42),0)
	m.autopilot={"wish":Vector3.FORWARD,"climb":false,"bite":true}
	await run(190)
	await shot("Bohrkart")
	still()
	var sheet=[["Fips",1,5,"Größter Vielfraß","2381 Einheiten Käse verputzt"],["Rosi",5,7,"Katzenspielzeug","4 Mal plattgemacht"],["Odin",7,6,"Raufbold","17 Mäuse verkloppt"],["Bert",2,12,"Flugmaus des Tages","9 Mal durch die Luft geflogen"]]
	m.shop.show_results(["Emmentaler-Ecke",.46,512.0,sheet])
	await run(130)
	await shot("Abrechnung")
