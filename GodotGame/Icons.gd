extends Node
# Renders the real 3D models into small transparent icons, one per frame.
var g
var done={}
var queue=[]
var view=SubViewport.new()
var cam=Camera3D.new()
var stage=Node3D.new()
var state=0
var wait=0
var current=""
signal changed

func _ready():
	view.size=Vector2i(176,176)
	view.own_world_3d=true
	view.transparent_bg=true
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(view)
	view.add_child(stage)
	view.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.position=Vector3(0,0,60)
	cam.far=200
	var env=Environment.new()
	env.background_mode=Environment.BG_CLEAR_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff1e0")
	env.ambient_light_energy=.75
	cam.environment=env
	for v in [[-38,-35,1.2],[-20,140,.5]]:
		var l=DirectionalLight3D.new()
		view.add_child(l)
		l.rotation_degrees=Vector3(v[0],v[1],0)
		l.light_energy=v[2]
	for i in 6:queue.append("Tool"+str(i+1))
	for k in ["Mouse0","Hat11","Gem","Bomb","Pack","Needle"]:queue.append(k)
	for i in 5:queue.append("Bot"+str(i))
	for i in 5:queue.append("Kart"+str(i))
	for i in 12:if i!=10:queue.append("Hat"+str(i+1))
	for i in range(1,8):queue.append("Mouse"+str(i))

func icon(key):return done.get(key)

func _process(_dt):
	if DisplayServer.get_name()=="headless":return
	if state==0:
		if queue.is_empty():
			set_process(false)
			view.queue_free()
			return
		current=queue.pop_front()
		for c in stage.get_children():
			stage.remove_child(c)
			c.queue_free()
		var n=load("res://Models/"+current+".glb").instantiate()
		stage.add_child(n)
		var turn=Vector3(.3,-.6,0)
		if current.begins_with("Tool"):turn=Vector3(.15,[0.0,1.2,1.1,1.0,.9,1.2,.3][int(current.right(1))],-.7)
		if current.begins_with("Kart") or current.begins_with("Mouse"):turn=Vector3(.2,-.55,0)
		if current=="Needle":turn=Vector3(0,0,-.75)
		if current=="Pack":turn=Vector3(.2,2.6,0)
		n.rotation=turn
		var box=AABB()
		var first=true
		for m in n.find_children("*","MeshInstance3D",true,false):
			var a=m.global_transform*m.get_aabb()
			box=a if first else box.merge(a)
			first=false
		n.position=-box.get_center()
		cam.size=maxf(box.size.x,box.size.y)*1.08
		view.render_target_update_mode=SubViewport.UPDATE_ONCE
		state=1
		wait=2
	else:
		wait-=1
		if wait<=0:
			done[current]=ImageTexture.create_from_image(view.get_texture().get_image())
			state=0
			changed.emit()
