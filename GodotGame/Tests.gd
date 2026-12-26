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
	game.buy(5,3)
	assert(game.points()==4)
	game.players[1][0]=game.BASE
	game.buy(5,3)
	assert(game.points()==0 and game.state[5][3]==1)
	game.buy(4,0)
	assert(game.points()==4)
	for i in 12:
		assert(game.atlas.path_to(i*100+93).size()>0)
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
	game.buy(5,1193)
	var before=game.state[5].duplicate()
	game.sync(game.snapshot(),game.players,0,0,[0,0,0])
	assert(game.state[5]==before and game.specialty(11)>=1)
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
	print("PASS: base, atlas, gear, machines, replication, sprint, finale, restart")
	quit()
