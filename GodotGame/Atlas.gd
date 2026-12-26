extends Control
const NAMES=["Stahlzahn","Glück","Hebelkraft","Federwerk","Turboöl","Fließband","Handel","Goldrausch","Teamgeist","Sprint","Schatzsuche","Motor"]
const BONUS=["Bisskraft","Dreifachtreffer","Werkzeugkraft","Maschinenkraft","Maschinenkraft","Maschinenkraft","Einkommen","Goldzeit","Gesamtkraft","Lauftempo","Fundbonus","Fahrzeugkraft"]
const SCALE=[1.5,0.5,1.0,1.5,1.2,1.0,1.0,0.2,0.6,0.6,1.8,1.6]
const NICK=["Lehrling","Feinschliff","Schmied","Kernstück","Gabelung","Seitenweg","Geheimfach","Abzweig","Werkbank","Meisterstück"]
var nodes=[]
var edges=[]
var links=[]
var game
var center=Vector2(470,280)
var zoom=0.76
var selected=0
var hover=-1

func connect_pair(a,b):
	edges.append([a,b])
	links[a].append(b)
	links[b].append(a)

func _init():
	clip_contents=true
	mouse_filter=MOUSE_FILTER_STOP
	for i in 1200:
		var arm=int(i/100)
		var tier=int(i%100/10)
		var j=i%10
		var r=240+tier*202
		var w=0.205*r
		var offset=[Vector2(0,0),Vector2(50,0),Vector2(100,0),Vector2(150,0),Vector2(50,-w*0.49),Vector2(100,-w*0.76),Vector2(150,-w),Vector2(50,w*0.49),Vector2(100,w*0.76),Vector2(150,w)][j]
		nodes.append((Vector2(r,0)+offset).rotated(arm*PI/6-PI/2))
		links.append([])
	for i in 1200:
		var j=i%10
		if j==0:
			if i%100>0:connect_pair(i,i-7)
			else:connect_pair(i,(i+100)%1200)
		else:connect_pair(i,i-[0,1,1,1,4,1,1,7,1,1][j])
		if j==9:connect_pair(i,(i+97)%1200)
		if j in [5,8]:connect_pair(i,i-j+2)

func reachable(i):
	if i%100==0:return true
	for k in links[i]:
		if game.state[5][k]:return true
	return false

func tint(i):
	return Color.from_hsv(int(i/100)/12.0,0.54,1)

func _gui_input(e):
	if e is InputEventMouseMotion:
		if e.button_mask&MOUSE_BUTTON_MASK_LEFT:center+=e.relative
		hover=-1
		var dist=18.0
		for i in nodes.size():
			var d=(nodes[i]*zoom+center).distance_to(e.position)
			if d<dist:
				dist=d
				hover=i
		queue_redraw()
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT and hover!=-1:selected=hover
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var next=clamp(zoom*(1.18 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 0.847),0.11,2.1)
			center=e.position+(center-e.position)*next/zoom
			zoom=next
		queue_redraw()

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("29213e"))
	for k in 10:draw_arc(center,(240+k*202)*zoom,0,TAU,128,Color("3b3051"),1,true)
	for e in edges:
		var a=center+nodes[e[0]]*zoom
		var b=center+nodes[e[1]]*zoom
		var c=Color("645878")
		if game.state[5][e[0]] and game.state[5][e[1]]:c=Color("ffcd49")
		draw_line(a,b,c,max(1,3*zoom),true)
	for j in range(1,route.size()):
		draw_line(center+nodes[route[j-1]]*zoom,center+nodes[route[j]]*zoom,Color("79ffbe"),max(2,5*zoom),true)
	for i in 1200:
		var p=center+nodes[i]*zoom
		if not Rect2(-40,-40,size.x+80,size.y+80).has_point(p):continue
		var r=max(2,(16 if i%10 in [0,3,6,9] else 11)*zoom)
		var owned=game.state[5][i]
		var col=tint(i)
		if i%100 in [33,63,93]:
			draw_rect(Rect2(p-Vector2.ONE*(r+3),Vector2.ONE*(r+3)*2),Color("ffcc59"),false,2)
		if i==selected or i==hover:draw_circle(p,r+4,Color.WHITE)
		draw_circle(p,r,col if reachable(i) or owned else col.darkened(0.52))
		draw_circle(p,r*0.77,Color("ffce46") if owned else Color("362745"))
		if owned or reachable(i):draw_circle(p,r*0.37,Color("6d3d22") if owned else col)
		if zoom>0.41 and i%100==0:
			var label=center+nodes[i]*zoom*0.66
			draw_string(ThemeDB.fallback_font,label-Vector2(57,-5),NAMES[int(i/100)],HORIZONTAL_ALIGNMENT_CENTER,114,13,col)
	draw_circle(center,34*zoom,Color("ffc045"))
	draw_circle(center-Vector2(8,6)*zoom,8*zoom,Color("ab5f2e"))
	draw_circle(center+Vector2(11,10)*zoom,6*zoom,Color("ab5f2e"))

var route=[]
var last_key=Vector2(-1,-1)
func path_to(i):
	if game.state[5][i]:return []
	var prev={i:-1}
	var todo=[i]
	var idx=0
	while idx<todo.size():
		var v=todo[idx]
		idx+=1
		if reachable(v):
			var steps=[]
			while v!=-1:
				steps.append(v)
				v=prev[v]
			return steps
		for k in links[v]:
			if not prev.has(k):
				todo.append(k)
				prev[k]=v
	return []

func update_path():
	var key=Vector2(selected,game.state[5].count(1))
	if key!=last_key:
		last_key=key
		route=path_to(selected)
		queue_redraw()
