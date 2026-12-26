
func shot(key):
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://"+key+".png")

func caption(layer,msg,x,y,w,font,c):
	var l=Label.new()
	layer.add_child(l)
	l.text=msg
	l.position=Vector2(x-w/2.0,y)
	l.size=Vector2(w,36)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",font)
	l.add_theme_color_override("font_color",Color(c))

func photo():
	set_process(false)
	music.stop()
	state=fresh()
	pos=BASE
	players[1]=[pos,0,false,false,0,0,false]
	state[0]=42
	state[1]=hp(42)*0.84
	state[7]=74
	for i in [3,33,133,203,343,407,515,605,733,809,915,1033,1133]:buy(5,i)
	show_menu(1)
	atlas.selected=63
	atlas.zoom=0.51
	atlas.center=Vector2(445,366)
	refresh()
	await shot("Talentatlas")
	overview()
	await shot("Gesamtansicht")
	atlas.zoom=1.03
	atlas.center=Vector2(444,1155)
	refresh()
	atlas.queue_redraw()
	await shot("Talentdetails")
	ui.hide()
	ring.hide()
	for b in bots:b.hide()
	for i in 3:
		caches[i].position=pocket(i)+Vector3.UP*1.7
		caches[i].rotation.y=atan2(caches[i].position.x,caches[i].position.z)
	var cam=$Camera
	$Cheese.scale=Vector3.ONE*radius()/10
	cam.position=Vector3(42,43,94)
	cam.look_at(Vector3(0,2,4))
	await shot("Insel")
	cam.position=BASE+Vector3(-6,4.7,10)
	cam.look_at(BASE+Vector3(0,1.97,-0.5))
	await shot("Bastelbau")
	for child in get_children():
		if child is Node3D and child!=cam and child!=$Sun:child.hide()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.fog_enabled=false
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=10
	cam.rotation=Vector3.ZERO
	cam.position=Vector3(0,0,20)
	cam.environment.ambient_light_energy=0.58
	$Sun.rotation_degrees=Vector3(-41,-33,0)
	$Sun.light_energy=0.98
	var names=["Maeuse","Werkzeuge","Fahrzeuge","Maschinen","Bohrkart","Werkzeugdetails"]
	for page_id in 6:
		var col=["fee7bd","d7f0e2","d6eafa","f3e5ff","ffe1b4","eadcf6"][page_id]
		cam.environment.background_color=Color(col)
		var stage=factory.pivot(self)
		var layer=CanvasLayer.new()
		add_child(layer)
		if page_id!=4:
			caption(layer,["DIE KNABBERBANDE","HANDWERKZEUGE","FAHRZEUGE","AUTOMATISCHE MASCHINEN","","WERKZEUGE IM DETAIL"][page_id],640,13,1160,32,"3e2e48")
		var n=[8,6,5,10,1,6][page_id]
		var columns=[4,3,3,5,1,3][page_id]
		for i in n:
			var row=int(i/columns)
			var count=min(columns,n-row*columns)
			var cx=640+(i%columns-(count-1)*0.5)*(1240.0/columns)
			var x=(cx-640)/72.0
			var y=(360-291-318*row)/72.0
			var root=factory.pivot(stage,x,y,0)
			root.rotation.x=0.23
			var rig=factory.pivot(root)
			rig.rotation.y=0.46 if i%2==0 else -0.46
			var label=""
			var r=1.42
			if page_id==5:
				var hand=factory.gear(rig,i+1)
				hand.position=Vector3(-0.74,0.63,0)
				hand.rotation=Vector3(0,[1.55,1.30,-1.25,0.66,-1.16,0.25][i],-0.44)
				rig.rotation.y=0.0
				rig.scale=Vector3.ONE*1.22
				label=TOOLS[i+1]
				r=1.86
			elif page_id==0 or page_id==1:
				var m=model("Mouse"+str(i))
				m.reparent(rig,false)
				if page_id==0:
					if row:factory.hat(m,i-3)
					label=["Zimt","Nebel","Karamell","Vanille","Bauhelm","Kochmütze","Zylinder","Krone"][i]
					rig.scale=Vector3.ONE*0.79
				else:
					var gear_node=factory.gear(m,i+1)
					gear_node.rotation.z=-0.52
					rig.rotation.y=0.33
					if i in [0,1,4]:gear_node.rotation.y=0.86
					rig.position.x=-0.55
					label=TOOLS[i+1]
					rig.scale=Vector3.ONE*0.92
					r=1.8
			elif page_id==2 or page_id==4:
				var k=i if page_id==2 else 0
				factory.vehicle(rig,k)
				var m=model("Mouse"+str(i))
				m.reparent(rig,false)
				m.position.y=1.03
				if page_id==4 or i>0:factory.hat(m,1 if page_id==4 else i)
				rig.rotation.y=0.81
				rig.scale=Vector3.ONE*0.60
				rig.position.x=-0.35
				r=1.94
				label=TOOLS[k+7]
				if page_id==4:
					root.position=Vector3(-0.75,-3.75,0)
					root.scale=Vector3.ONE*2.70
					r=2.2
			else:
				var b=bots[i]
				b.reparent(rig,false)
				b.show()
				if i<5:
					b.position.y=0.91 if i!=2 else 1.41
					rig.scale=Vector3.ONE*1.05
				else:
					b.scale=Vector3.ONE*0.74
					rig.rotation.y=0.69
					rig.position.x=-0.45
				label=MACHINES[i]
				r=1.55
			factory.tube(root,"c7a472",0,-0.12,0,r,0.2)
			factory.tube(root,"fff8e4",0,-0.018,0,r,0.12)
			if page_id!=4:caption(layer,label,cx,334+318*row,246,21,"392842")
		await shot(names[page_id])
		stage.queue_free()
		layer.queue_free()
		await get_tree().process_frame
	get_tree().quit()
