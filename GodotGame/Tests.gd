extends SceneTree

func _initialize():
	call_deferred("run_checks")

func run_checks():
	var game=load("res://Main.tscn").instantiate()
	game.path="user://regression-only.save"
	root.add_child(game)
	game.state=game.fresh()
	game.set_process(false)
	game.players[1]=[game.pos,0,false,false,0,0,false]
	game.buy(1,3)
	assert(game.points()==4)
	assert(game.moon.deposits.size()==30)
	for chunk in game.moon.deposits:
		var center=Vector3(chunk.position.x,0,chunk.position.z)
		assert(game.moon.resolve(center,1.3).distance_to(center)<0.02)
	for dock in game.moon.station_pos:
		assert(abs(game.moon.ground(dock))<0.01)
		assert(game.station_near(dock)>=0)
	game.tick=1
	game.players[1][2]=true
	for i in 7:
		var ore=game.moon.deposits[i].position
		game.players[1][0]=Vector3(ore.x,0,ore.z)
		for j in 10:game.freight()
	assert(game.cargo[1]==6 and game.depleted==63)
	game.players[1][0]=game.BASE
	game.freight()
	game.freight()
	assert(game.cargo[1]==0 and game.state[2]==300)
	game.players[1][2]=false
	game.pos=game.BASE
	game.show_menu(3)
	game.bench.select(1)
	game.bench.activate()
	assert(game.state[6]==3)
	game.show_menu(0)
	for i in 10:game.bench.select(i)
	game.show_menu(-1)
	game.state=game.fresh()
	game.players[1][0]=game.BASE
	game.buy(1,3)
	assert(game.points()==0 and game.cargo_limit()==7)
	game.buy(1,3)
	assert(game.state[4][3]==1)
	game.buy(4,0)
	assert(game.points()==4 and game.cargo_limit()==6)
	var legacy=game.fresh()
	legacy[0]=30
	legacy[2]=1462.0
	legacy[7]=19
	legacy[4]=[1,1,1,1,1,1,1,1,1,1,1,1]
	legacy[5]=PackedByteArray()
	legacy[5].resize(1200)
	legacy[5].fill(1)
	game.state=game.migrate(legacy)
	assert(game.points()==203 and game.state[2]==1462.0)
	game.show_menu(1)
	assert(game.upgrades.rows.size()==6)
	for i in 6:game.upgrades.rows[i].pressed.emit()
	assert(game.points()==179)
	game.refresh()
	game.show_menu(-1)
	for i in 6:game.buy(1,2)
	assert(game.state[4][2]==5 and not game.available(1,2))
	game.buy(4,0)
	assert(game.points()==203)
	game.state[0]=90
	game.state[2]=1e14
	game.state[7]=120
	for i in 10:
		game.state[2]=1e14
		game.buy(6,i)
	game.state[2]=1e14
	for level in game.state[3]:assert(level>0)
	for i in range(1,12):game.buy(3,i)
	assert(game.state[6]==4095)
	game.buy(1,0)
	var before=game.state[4].duplicate()
	game.sync(game.snapshot(),game.players,0,0,[0,0,0])
	assert(game.state[4]==before and game.state[4][0]==1)
	game.tick=340
	game.sprint_event()
	game.tick+=1
	for j in 3:
		game.players[1][0]=game.gate_pos()
		game.sprint_event()
	assert(game.race_time==0 and game.gold==180)
	game.state[0]=99
	game.state[1]=0.1
	game.simulate()
	assert(game.state[0]==100 and game.radius()==0)
	game.restart()
	assert(game.state[0]==0 and game.state[7]==0)
	print("PASS: terrain, ore, freight, workbench, base, upgrade migration, purchases, refund, gear, machines, replication, sprint, finale, restart")
	quit()
