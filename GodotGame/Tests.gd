extends SceneTree
# godot --headless --fixed-fps 60 --script res://Tests.gd            rules
# godot --headless --fixed-fps 60 --script res://Tests.gd -- run     a bot plays the first loaf
# Two processes, first "-- server", then "-- client"                 real ENet session
var game
var failed=0

func check(ok,what):
	if not ok:
		failed+=1
		printerr("FAIL: ",what)

func frames(n):for i in n:await physics_frame

func _initialize():
	var mode="rules"
	for a in OS.get_cmdline_user_args():mode=a
	game=load("res://Main.tscn").instantiate()
	game.path="user://test-%s.save"%mode
	game.opts_path="user://test-%s.cfg"%mode
	for f in [game.path,game.opts_path]:if FileAccess.file_exists(f):DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	root.add_child(game)
	await frames(2)
	game.s.seed=4242
	game.start_loaf()
	match mode:
		"run":await play_through()
		"server":await server()
		"client":await client()
		"rules":await rules()
	print("PASS "+mode if failed==0 else "FAILED %d"%failed)
	game.played=false
	game.cheese.finish()
	quit(1 if failed else 0)

func rules():
	for i in range(1,12):if i<7:game.factory.asset(game,"Tool"+str(i)).queue_free()
	# Every loaf shape can be built, carved identically and packed.
	for i in 8:
		game.cheese.build(i,99)
		var before=game.cheese.left
		check(before>2000,"loaf %d has volume"%i)
		var rng=RandomNumberGenerator.new()
		var p=Vector3.ZERO
		var free=false
		while not free:
			p=game.cheese.random_inside(rng,-2.6)
			free=game.cheese.bubbles.all(func(b):return b[0].distance_to(p)>b[1]+3)
		var gone=game.cheese.carve(p,2.0)
		check(gone>10 and absf(before-gone-game.cheese.left)<.01,"carve bookkeeping %d"%i)
		check(not game.cheese.solid(p) and game.cheese.covered(p-Vector3.UP*1.4)==(game.cheese.ray(p,Vector3.UP,game.cheese.H+3)!=null),"hole and roof")
		check(game.cheese.carve(p,2.0)<.01,"second identical bite is empty")
		var data=game.cheese.pack()
		var copy=game.cheese.field.duplicate()
		game.cheese.build(i,1)
		check(game.cheese.unpack(data) and game.cheese.field==copy,"field round trip %d"%i)
	game.start_loaf()
	while game.cheese.busy():await process_frame
	check(game.cheese.chunks.size()>4,"chunks meshed")
	game.enter()
	await frames(20)
	check(game.hero.body.is_on_floor(),"mouse stands on the table")
	check(game.players.has(1) and game.rigs.has(1),"own rig")
	# Buying
	game.s.money=1e9
	game.s.gems=200
	for i in range(1,12):game.buy("tool",i)
	check(game.s.tools==4095,"all tools")
	for i in 6:for j in 7:game.buy("up",i)
	check(game.s.ups==[5,5,5,5,5,5],"talents stop at five")
	for i in 5:for j in 7:game.buy("bot",i)
	check(game.s.bots==[5,5,5,5,5],"machines stop at five")
	for i in 13:game.buy("hat",i)
	check(game.s.hats==8191 and game.opts.hat==12,"hats")
	var had=game.s.money
	game.buy("tool",3)
	game.buy("nonsense",0)
	game.buy("tool",-4)
	check(game.s.money==had,"no double or invalid purchase")
	for i in 12:
		game.tool=i
		await frames(3)
	game.tool=6
	game.toggle_ride()
	check(game.tool==11,"ride")
	game.toggle_ride()
	check(game.tool==6,"step off keeps hand tool")
	for i in 6:
		game.shop.show_shop(i)
		await frames(2)
	game.shop.show_pause()
	game.shop.show_pause(true)
	game.shop.close()
	await frames(30)
	check(game.bots.size()==25,"machines visible")
	var m0=game.s.money
	await frames(240)
	check(game.s.money>m0,"machines earn")
	game.s.bots=[0,0,0,0,0]
	# Digging fills the pack up to its limit, the scale pays out.
	game.hero.place(Vector3(0,.2,20))
	game.players[1].p=game.hero.pos()
	game.players[1].t=0
	var spot=game.cheese.ray(Vector3(3,3,40),Vector3.FORWARD,60)
	game.dig(spot,false)
	check(game.packs[1]>.5,"crumbs in the pack")
	game.dig(spot,false)
	var one=game.packs[1]
	game.dig(spot,false)
	check(game.packs[1]==one,"bite cooldown")
	game.dig(Vector3(500,0,0),false)
	game.packs[1]=game.capacity()
	game.hero.place(game.HOPPER+Vector3(-4,.2,-3))
	m0=game.s.money
	await frames(120)
	check(game.packs[1]==0 and is_equal_approx(game.s.money-m0,game.capacity()*game.value()),"scale pays every crumb")
	# Loot: uncover, carry, sell
	var n=-1
	for i in game.loot.list.size():if game.loot.list[i].kind=="needle":n=i
	check(game.loot.list[n].mode==game.loot.BURIED,"needle starts buried")
	var at=game.loot.list[n].node.position
	check(game.cheese.outline(game.cheese.shape,game.cheese.R,game.cheese.H,at)<-2.5,"needle is deep")
	game.cheese.carve(at,2.5)
	game.loot.uncover(at,2.5)
	check(game.loot.list[n].mode==game.loot.LOOSE,"needle breaks loose")
	game.players[1].p=at
	game.grab(n)
	check(game.has_needle(1) and game.burden()<.7,"needle is heavy")
	game.next_loaf()
	check(game.s.loaf==0,"no next loaf without the needle")
	# Full paws do not trap a mouse deep inside the cheese
	game.hero.place(Vector3(0,.2,34))
	game.cheese.carve(Vector3(0,1.2,0),1.6)
	await frames(60)
	game.hero.place(Vector3(0,.4,0))
	await frames(10)
	game.autopilot={"wish":Vector3(0,0,-1),"climb":false,"bite":false}
	game.hero.yaw=0.0
	await frames(500)
	check(game.carrying(1)==n and game.hero.pos().z<-5,"needle carrier munches out of a cave (%.1f)"%game.hero.pos().z)
	game.autopilot=null
	game.hero.place(game.HOPPER+Vector3(-4,.2,-3))
	await frames(30)
	check(game.s.needle and game.s.trophies==1 and not game.carry.has(1),"needle delivered")
	# Bomb
	game.put("bomb",Vector3(0,1,30))
	var bomb=game.loot.list.size()-1
	game.hero.place(Vector3(0,.2,28))
	game.players[1].p=game.hero.pos()
	game.grab(bomb)
	await frames(5)
	var left=game.cheese.left
	game.toss(Vector3(0,5,-24))
	await frames(150)
	check(game.loot.list[bomb].mode==game.loot.GONE and game.cheese.left<left-30,"bomb blows up the cheese")
	# Cat: movement in the open is punished, tunnels and home are safe
	game.hero.place(Vector3(40,.2,20))
	game.autopilot={"wish":Vector3(1,0,0),"climb":false,"bite":false}
	await frames(10)
	check(game.seen(1),"moving mouse is seen")
	game.autopilot={"wish":Vector3.ZERO,"climb":false,"bite":false}
	game.packs[1]=100.0
	await frames(40)
	check(not game.seen(1),"still mouse is ignored")
	game.slam(game.hero.pos())
	await frames(100)
	check(game.packs[1]==50.0,"paw costs half the crumbs")
	await frames(150)
	check(game.at_home(game.SPAWN) and not game.at_home(Vector3(0,0,30)),"home zone")
	game.hero.place(Vector3(0,-20,0))
	await frames(5)
	check(game.hero.pos().y>-1,"falling off the table is not the end")
	# Catapult reaches the loaf
	game.hero.place(game.TRAP+Vector3.UP*1.3)
	var top=0.0
	for i in 150:
		await physics_frame
		top=maxf(top,game.hero.pos().y)
	check(top>game.cheese.H and Vector2(game.hero.pos().x,game.hero.pos().z).length()<30,"catapult")
	# Save, reload, next loaf
	game.save()
	var money=game.s.money
	var field=game.cheese.field.duplicate()
	game.s=game.fresh()
	check(game.load_save() and is_equal_approx(game.s.money,money) and game.cheese.field==field,"save round trip")
	game.cheese.left=game.cheese.total*.75
	game.next_loaf()
	check(game.s.loaf==0,"loaf needs to be a third eaten")
	game.cheese.left=game.cheese.total*.6
	game.next_loaf()
	check(game.s.loaf==1 and not game.s.needle and game.shop.mode=="results","next loaf with awards")
	await frames(5)
	game.shop.close()
	game.polished(100.0)
	check(game.cheese.eaten()==1,"polished")
	for i in 14:
		game.s.loaf=i
		game.cheese.build(i,5)
		game.loot.scatter(i,5)
		var ok=false
		for it in game.loot.list:if it.kind=="needle" and game.cheese.outline(game.cheese.shape,game.cheese.R,game.cheese.H,it.node.position)<-2.5:ok=true
		check(ok,"loaf %d hides a needle"%i)

func play_through():
	# A blind but honest player: digs at random spots, sells full packs, spends the money
	# and only heads for the needle once it is close enough to smell.
	seed(7)
	game.enter()
	var rng=RandomNumberGenerator.new()
	rng.seed=5
	var t=0.0
	var trips=0
	var diary=[]
	var pilot={"wish":Vector3.ZERO,"climb":false,"bite":false}
	game.autopilot=pilot
	var stall=0.0
	var last=Vector3.ZERO
	var loaded=false
	var spot=game.cheese.random_inside(rng,-2.0)
	var patience=0.0
	var loaves=0
	while t<1300 and loaves<2:
		await physics_frame
		t+=1/60.0
		var p=game.hero.pos()
		var needle
		for it in game.loot.list:if it.kind=="needle":needle=it
		var held=game.carrying(1)
		var full=game.packs.get(1,0.0)>=game.capacity()-.5
		if full:loaded=true
		if game.can_advance() and held==null and not full:
			diary.append("[Laib %d fertig %ds, %d%%, %d Kristalle, %d Fahrten]"%[game.s.loaf+1,t,game.cheese.eaten()*100,game.s.gems,trips])
			loaves+=1
			game.next_loaf()
			game.shop.close()
			spot=game.cheese.random_inside(rng,-2.0)
			continue
		var goal=spot
		if loaded or held!=null:goal=game.HOPPER
		elif needle.mode==game.loot.LOOSE or needle.mode==game.loot.BURIED and needle.node.position.distance_to(p)<4.5:goal=needle.node.position
		patience+=1/60.0
		if spot.distance_to(p)<2.5 or patience>25:
			spot=game.cheese.random_inside(rng,-2.0)
			patience=0.0
		if loaded and game.packs.get(1,0.0)<=0:
			loaded=false
			trips+=1
			for i in range(1,7):if game.can_buy("tool",i):
				game.buy("tool",i)
				diary.append("%s %ds"%[game.TOOLS[i][0],t])
			for i in [0,2,1]:if game.can_buy("up",i) and game.s.ups[i]<=game.s.tools/4:
				game.buy("up",i)
				diary.append("%s%d %ds"%[game.UPS[i][0],game.s.ups[i],t])
		if held==null and needle.mode==game.loot.LOOSE and needle.node.position.distance_to(p)<4:game.grab(game.loot.list.find(needle))
		var flat=Vector3(goal.x-p.x,0,goal.z-p.z)
		game.hero.yaw=atan2(-flat.x,-flat.z)
		game.hero.pitch=0.0 if held!=null or goal==game.HOPPER else clampf(atan2(goal.y-p.y-1.2,flat.length()),-.9,.6)
		pilot.wish=flat.normalized() if flat.length()>1.2 else Vector3.ZERO
		pilot.bite=held==null
		stall=stall+1/60.0 if p.distance_to(last)<.02 else 0.0
		last=p
		pilot.climb=stall>.5 or (p.y+.5<goal.y and flat.length()<3)
		if stall>4:
			game.hero.fling(Vector3(randf_range(-6,6),12,randf_range(-6,6)),.5)
			stall=0
	print("after %d s, %d trips, loaf %d, money %d: %s"%[t,trips,game.s.loaf+1,game.s.money,", ".join(diary)])
	check(loaves>=2,"bot finishes loaves")
	check(game.s.tools>3,"bot can afford tools")

func server():
	game.enter()
	game.host()
	game.cheese.carve(Vector3(0,3,12),3.0)
	var t=0
	while game.players.size()<2 and t<1800:
		await physics_frame
		OS.delay_msec(8)
		t+=1
	check(game.players.size()==2,"guest joined")
	var guest=0
	for id in game.players:if id!=1:guest=id
	game.hero.place(Vector3(3,.2,30))
	for i in 420:
		await physics_frame
		OS.delay_msec(8)
		if i==60:bite_as_host()
		if i==90:game.lift(guest)
		if i==150:check(game.lifted_by(guest)==1,"host carries guest")
		if i==160:game.toss(Vector3(0,8,-20))
	check(game.packs.get(guest,0.0)>0,"guest digs through the host")
	check(game.profiles[guest][0]=="Testgast","profile")
	check(game.stats[guest].fly>=1,"thrown guest counts as flight")
	print("HASH ",hash(game.cheese.field))
	game.say_all.rpc("ENDE","ffffff")
	for i in 60:
		await physics_frame
		OS.delay_msec(8)

func client():
	game.opts.name="Testgast"
	game.join("127.0.0.1")
	var t=0
	while not game.playing and t<1200:
		await physics_frame
		OS.delay_msec(8)
		t+=1
	check(game.playing and game.guest,"joined")
	check(game.cheese.at(Vector3(0,3,12))==0,"late joiner sees old holes")
	game.hero.place(Vector3(3,.2,27))
	var flew=0.0
	for i in 420:
		await physics_frame
		OS.delay_msec(8)
		if i in [30,70]:
			game.hero.place(Vector3(2,.2,17))
		if i in [45]:
			var hit=game.cheese.ray(game.hero.eye(),Vector3(0,-.1,-1),14)
			check(hit!=null,"cheese in reach")
			game.ask("dig",[hit,false])
		if i==74:game.hero.place(Vector3(3,.2,27))
		if i>160:flew=maxf(flew,game.hero.pos().y)
	check(flew>2.5,"guest was thrown (%.1f)"%flew)
	check(game.players.size()==2,"sees both mice")
	for i in 1200:
		await physics_frame
		OS.delay_msec(8)
		if game.notices.any(func(n):return n[0]=="ENDE"):break
	print("HASH ",hash(game.cheese.field))

func bite_as_host():
	game.cheese.carve(Vector3(8,4,8),2.0)
	game.crumbled.rpc(Vector3(8,4,8),2.0)
