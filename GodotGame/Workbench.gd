extends Control
const ORDER=[0,5,1,6,2,7,3,8,4,9]
var g
var machines
var rows=[]
var chosen=-1
var preview
var stand
var buy_button
var category
var item_title
var spec
var cost_line

func line(x,y,sz,c):
	var label=Label.new()
	add_child(label)
	label.position=Vector2(x,y)
	label.add_theme_font_size_override("font_size",sz)
	label.add_theme_color_override("font_color",Color(c))
	return label

func setup(game,mode):
	g=game
	machines=mode==0
	position=Vector2(18,84)
	size=Vector2(884,412)
	for i in (10 if machines else 12):
		var idx=ORDER[i] if machines else i
		var b=g.widget(self,"",0,i*34,368,32,select.bind(idx),"fff8dc",16)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		rows.append(b)
	var field=ColorRect.new()
	add_child(field)
	field.color=Color("3e2921")
	field.position=Vector2(388,0)
	field.size=Vector2(496,256)
	var container=SubViewportContainer.new()
	add_child(container)
	container.position=field.position
	container.size=field.size
	container.stretch=true
	preview=SubViewport.new()
	preview.own_world_3d=true
	preview.transparent_bg=true
	preview.msaa_3d=Viewport.MSAA_2X
	container.add_child(preview)
	var camera=Camera3D.new()
	preview.add_child(camera)
	camera.position=Vector3(0,2.4,6)
	camera.look_at(Vector3(0,1.35,0))
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=4.2
	for side in [-1,1]:
		var light=DirectionalLight3D.new()
		preview.add_child(light)
		light.rotation_degrees=Vector3(-42,side*47,0)
		light.light_energy=1.28 if side<0 else 0.63
	category=line(404,12,13,"8ed7e9")
	item_title=line(390,267,24,"ffffff")
	spec=line(390,304,16,"b8d1df")
	cost_line=line(390,342,15,"ffbf48")
	buy_button=g.widget(self,"",388,366,496,40,activate,"ffcb39",17)
	select(0 if machines else (g.tool if g.tool else 1))

func activate():
	g.select_item(chosen)
	if g.page in [0,3]:update_prices()

func select(idx):
	if chosen==idx:return
	chosen=idx
	if stand:stand.queue_free()
	stand=Node3D.new()
	preview.add_child(stand)
	if machines:
		var b=g.bots[idx].duplicate()
		stand.add_child(b)
		b.position=Vector3(0,1.3 if idx<5 else 0,0)
		b.rotation=Vector3.ZERO
		b.scale=Vector3.ONE*1.25
		category.text="AUTOMATIK"
	elif idx>=7:
		g.factory.vehicle(stand,idx-7)
		stand.position.y=0.25
		category.text="FAHRZEUG"
	else:
		var mouse=load("res://Models/Mouse0.glb").instantiate()
		stand.add_child(mouse)
		if idx:
			var hand=g.factory.gear(mouse,idx)
			hand.rotation.z=-0.52
			hand.rotation.y=1.1 if idx in [1,2,5] else -1.0
		category.text="WERKZEUG"
	for i in rows.size():
		var selected=(ORDER[i] if machines else i)==idx
		rows[i].add_theme_stylebox_override("normal",g.style("ffcb39" if selected else "fff8dc"))
	update_prices()

func _process(_delta):
	if stand:stand.rotation.y=0.48+0.68*sin(g.clock*0.68)

func update_prices():
	if chosen<0:return
	var s=g.state
	for i in rows.size():
		var j=ORDER[i] if machines else i
		var name_text=g.MACHINES[j] if machines else g.TOOLS[j]
		var status=""
		if machines:status="   × "+str(s[3][j])
		elif g.tool==j:status="   /   aktiv"
		elif j>=7 and g.preferred_kart==j and s[6]&(1<<j):status="   /   bereit"
		elif s[6]&(1<<j):status="   /   im Lager"
		rows[i].text="   %02d    "%(i+1)+name_text+status
	var k=chosen
	var owned=not machines and (s[6]&(1<<k))!=0
	var level=g.machine_level(k) if machines else g.LEVEL[k]
	item_title.text=g.MACHINES[k] if machines else g.TOOLS[k]
	if machines:
		spec.text="Dauerbetrieb    /    Stufe %d"%s[3][k]
	else:
		spec.text="Abbau ×%.2f    /    "%g.POWER[k]+g.POWERS[k]
	cost_line.text=""
	if not owned:
		cost_line.text=g.fmt(g.price(k) if machines else g.tool_price(k))+" Krümel"
		if s[0]<level:cost_line.text+="    /    Schicht %d"%(level+1)
		if not machines and s[7]<g.FIND[k]:cost_line.text+="    /    %d Kerne"%g.FIND[k]
	buy_button.disabled=(g.tool==k if owned else not g.available(0 if machines else 3,k))
	buy_button.text=("Aktiv" if g.tool==k else "Ausrüsten") if owned else ("Ausbauen" if machines and s[3][k] else "Kaufen")

	if owned and k>=7 and g.tool!=k:
		buy_button.disabled=g.preferred_kart==k
		buy_button.text="Bereit   [X]" if buy_button.disabled else "Bereitstellen"
