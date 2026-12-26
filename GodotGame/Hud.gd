extends Control
# Everything on screen while playing, drawn in one pass.
const FONT=preload("res://Fonts/Fredoka.ttf")
const INK=Color("3a1f1a")
const PAPER=Color("fff6e0")
const GOLD=Color("ffc42e")
const RED=Color("ff5a48")
const MINT=Color("5fe0b0")
const ICE=Color("7fe9ff")
var g
var shown_money=0.0
var pop=0.0
var nudge=0.0
var intro=0.0
var help=false

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE

func pop_money():pop=1.0
func nudge_pack():nudge=1.0

func _process(dt):
	visible=g.playing
	if not visible:return
	intro+=dt
	pop=maxf(0,pop-dt*2.6)
	nudge=maxf(0,nudge-dt*2.6)
	if g.s.money>shown_money+.5:pop=maxf(pop,.35)
	shown_money=lerpf(shown_money,g.s.money,1-exp(-dt*9))
	queue_redraw()

func words(p,s,n=20,c=PAPER,align=HORIZONTAL_ALIGNMENT_LEFT,w=-1.0,outline=7):
	if align==HORIZONTAL_ALIGNMENT_CENTER and w<0:
		w=900
		p.x-=450
	if align==HORIZONTAL_ALIGNMENT_RIGHT and w<0:
		w=900
		p.x-=900
	var o=INK
	o.a=c.a
	if outline:draw_string_outline(FONT,p,s,align,w,n,outline,o)
	draw_string(FONT,p,s,align,w,n,c)

func width(s,n):return FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x

func pill(r,c=PAPER,border=INK,radius=16,thick=4):
	var b=StyleBoxFlat.new()
	b.bg_color=c
	b.border_color=border
	b.set_border_width_all(thick)
	b.border_width_bottom=thick+2
	b.set_corner_radius_all(radius)
	b.anti_aliasing_size=1.2
	draw_style_box(b,r)

func pic(key,r,tint=Color.WHITE):
	var t=g.icons.icon(key)
	if t:draw_texture_rect(t,r,false,tint)

func bar(r,f,c,back=Color("4a2c26")):
	pill(r,back,INK,int(r.size.y*.5),4)
	if f>.01:
		var inner=Rect2(r.position+Vector2(5,5),Vector2(maxf(r.size.y-11,(r.size.x-10)*clampf(f,0,1)),r.size.y-12))
		pill(inner,c,c,int(inner.size.y*.5),0)
		draw_line(inner.position+Vector2(6,3.5),inner.position+Vector2(inner.size.x-6,3.5),Color(1,1,1,.45),2.5,true)

func keycap(x,y,key,text,c=PAPER):
	var w=maxf(34,width(key,17)+20)
	pill(Rect2(x,y,w,33),PAPER,INK,9,3)
	words(Vector2(x,y+22),key,17,INK,HORIZONTAL_ALIGNMENT_CENTER,w,0)
	words(Vector2(x+w+9,y+24),text,20,c)
	return w+width(text,20)+34

func prompts(y,items):
	var total=-22.0
	for v in items:total+=maxf(34,width(v[0],17)+20)+width(v[1],20)+34
	var x=(size.x-total)*.5
	for v in items:x+=keycap(x,y,v[0],v[1])

func _draw():
	if not g or not g.playing:return
	var W=size.x
	var Hh=size.y
	var s=g.s
	var hero=g.hero
	cat_warning(W,Hh)
	# Wallet
	var beat=1+.12*sin(pop*PI)
	var cash=g.fmt(shown_money)
	draw_set_transform(Vector2(20,18),0,Vector2.ONE*beat)
	pill(Rect2(0,0,82+width(cash,30),54))
	pic("Hat11",Rect2(6,2,50,50))
	words(Vector2(62,38),cash,30,INK,0,-1,0)
	draw_set_transform(Vector2.ZERO)
	pill(Rect2(20,80,66+width(str(s.gems),22),42),PAPER,INK,14,3)
	pic("Gem",Rect2(24,79,40,40))
	words(Vector2(64,109),str(s.gems),22,INK,0,-1,0)
	# Loaf progress
	var mid=W*.5
	var eaten=g.cheese.eaten()
	words(Vector2(mid,34),g.loaf_name(),23,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	bar(Rect2(mid-150,44,300,24),eaten/.94,GOLD)
	var mark=mid-145+290*g.QUOTA/.94
	draw_line(Vector2(mark,46),Vector2(mark,66),INK if eaten>=g.QUOTA else PAPER,4)
	words(Vector2(mid,63),"%d %% verputzt"%int(minf(100,eaten/.94*100)),15,PAPER,HORIZONTAL_ALIGNMENT_CENTER,-1,5)
	draw_circle(Vector2(mid+172,56),19,INK,true,-1,true)
	draw_circle(Vector2(mid+172,56),16,GOLD if s.needle else Color("7a5a4c"),true,-1,true)
	pic("Needle",Rect2(mid+154,38,36,36),Color.WHITE if s.needle else Color(.1,.05,.05,.75))
	words(Vector2(mid,98),g.objective(),19,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	messages(W)
	crew(W)
	markers(W,Hh)
	# Reticle
	if not hero.outside_view() or g.tool>=7:
		var hot=g.cheese.ray(hero.eye(),hero.aim_dir(),7.5 if g.tool>=7 else 5.0)!=null
		var c=Vector2(mid,Hh*.5)
		draw_circle(c,5 if hot else 3.6,INK,true,-1,true)
		draw_circle(c,3.2 if hot else 2.0,GOLD if hot else PAPER,true,-1,true)
	if hero.special_wait>0:
		draw_arc(Vector2(mid,Hh*.5),16,-PI/2,-PI/2+TAU*(1-hero.special_wait/g.special_time()),40,Color(INK,.8),6,true)
		draw_arc(Vector2(mid,Hh*.5),16,-PI/2,-PI/2+TAU*(1-hero.special_wait/g.special_time()),40,PAPER,3,true)
	backpack(W,Hh)
	hotbar(Hh)
	if hero.stamina<.985:
		bar(Rect2(mid-70,Hh*.5+46,140,15),hero.stamina,MINT if hero.stamina>.25 else RED)
	context(Hh)
	if not g.linked:words(Vector2(mid,Hh*.42),"Verbinde …",30,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	if help:manual(W,Hh)
	elif not g.shop.open:keycap(20,Hh-196 if s.tools!=1 else Hh-134,"H","Hilfe",Color(PAPER,.8))

func cat_warning(W,Hh):
	var c=g.cat
	if c.phase!=c.WARN and c.phase!=c.WATCH:return
	var beat=.5+.5*sin(g.clock*(9 if c.phase==c.WATCH else 5))
	var home=g.at_home(g.hero.pos())
	var cover=home or g.cheese.covered(g.hero.pos())
	var tint=Color(MINT if cover else RED,.26+.2*beat*(0.0 if cover else 1.0))
	var clear=Color(tint,0)
	var b=90.0
	for q in [[Vector2(0,0),Vector2(W,0),Vector2(W,b),Vector2(0,b)],[Vector2(0,Hh),Vector2(W,Hh),Vector2(W,Hh-b),Vector2(0,Hh-b)],[Vector2(0,0),Vector2(0,Hh),Vector2(b,Hh),Vector2(b,0)],[Vector2(W,0),Vector2(W,Hh),Vector2(W-b,Hh),Vector2(W-b,0)]]:
		draw_polygon(PackedVector2Array(q),PackedColorArray([tint,tint,clear,clear]))
	var text
	if c.phase==c.WARN:text="Die Katze kommt in %d …"%ceili(maxf(0,c.left))
	elif cover:text="Gut versteckt!"
	elif g.hero.moving or g.hero.biting:text="SIE SIEHT DICH!  Stillhalten!"
	else:text="Nicht bewegen …"
	var col=MINT if cover else (RED if c.phase==c.WATCH and (g.hero.moving or g.hero.biting) else GOLD)
	words(Vector2(W*.5,150+3*beat),text,34,col,HORIZONTAL_ALIGNMENT_CENTER,-1,11)

func messages(W):
	var y=26.0
	for i in range(g.notices.size()-1,-1,-1):
		var n=g.notices[i]
		var age=g.clock-n[2]
		if age>5:continue
		var a=clampf(5-age,0,1)
		var slide=maxf(0,1-age*6)*60
		var w=minf(width(n[0],17)+30,430)
		var c=PAPER
		c.a=a
		var x=W-w-20+slide
		pill(Rect2(x,y,w,36),Color(Color("4a2a24"),.92*a),Color(INK,a),12,3)
		words(Vector2(x+15,y+24),n[0],17,Color(Color(n[1]),a),0,w-20,0)
		y+=42

func crew(_W):
	if g.players.size()<2:return
	var y=138.0
	for id in g.players:
		var look=g.profiles.get(id,["Maus",0,0])
		var full=clampf(g.packs.get(id,0.0)/g.capacity(),0,1)
		pic("Mouse"+str(look[1]),Rect2(18,y,38,38))
		words(Vector2(60,y+18),look[0],16,GOLD if id==g.me() else PAPER,0,-1,5)
		bar(Rect2(60,y+23,84,12),full,GOLD)
		y+=44

func markers(W,Hh):
	var cam=g.hero.cam
	var goal=null
	var text="Krümelwaage"
	var load_now=g.packs.get(g.me(),0.0)
	var c=g.carry.get(g.me())
	if load_now>=g.capacity()*.75 or (c!=null and c>=0 and g.loot.list[c].kind!="bomb"):goal=g.HOPPER+Vector3.UP*7.5
	elif g.s.tools==1 and g.s.money>=g.TOOLS[1][3]:
		goal=g.World.HUB+Vector3(0,6,-3)
		text="Mäusebau"
	if goal!=null and g.hero.pos().distance_to(goal)>10:
		var p=project(cam,goal,W,Hh)
		var y=sin(g.clock*5)*4
		var tri=PackedVector2Array([p+Vector2(-13,-10+y),p+Vector2(13,-10+y),p+Vector2(0,9+y)])
		draw_colored_polygon(tri,GOLD)
		tri.append(tri[0])
		draw_polyline(tri,INK,4,true)
		words(p+Vector2(0,-20+y),"%s  %d m"%[text,g.hero.pos().distance_to(goal)],17,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	for i in g.loot.list.size():
		var it=g.loot.list[i]
		if it.kind=="needle" and it.mode==g.loot.LOOSE and g.hero.pos().distance_to(it.node.position)>5:
			var p=project(cam,it.node.position+Vector3.UP*2,W,Hh)
			pic("Needle",Rect2(p-Vector2(22,22),Vector2(44,44)))
	if g.hint_time>0:
		var fade=clampf(g.hint_time,0,1)
		for i in g.hints:
			if i>=g.loot.list.size():continue
			var it=g.loot.list[i]
			if it.mode>g.loot.LOOSE or cam.is_position_behind(it.node.position):continue
			var p=cam.unproject_position(it.node.position)
			var r=clampf(230.0/maxf(3,g.hero.pos().distance_to(it.node.position)),12,46)*(1+.12*sin(g.clock*9+i))
			var col=GOLD if it.kind=="needle" else (ICE if it.kind=="gem" else (RED if it.kind=="bomb" else PAPER))
			draw_arc(p,r,0,TAU,36,Color(INK,fade*.8),8,true)
			draw_arc(p,r,0,TAU,36,Color(col,fade),4,true)
			words(p+Vector2(0,7),"?",int(r),Color(col,fade),HORIZONTAL_ALIGNMENT_CENTER)
		if g.needle_hint!="":words(Vector2(W*.5,Hh*.66),g.needle_hint,28,Color(GOLD,fade),HORIZONTAL_ALIGNMENT_CENTER,-1,9)

func project(cam,at,W,Hh):
	var p
	if cam.is_position_behind(at):
		var side=cam.global_basis.x.dot(at-cam.global_position)
		p=Vector2(W if side>0 else 0.0,Hh*.6)
	else:p=cam.unproject_position(at)
	return p.clamp(Vector2(90,180),Vector2(W-90,Hh-190))

func backpack(W,Hh):
	var have=g.packs.get(g.me(),0.0)
	var cap=g.capacity()
	var f=clampf(have/cap,0,1)
	var full=f>.995
	var wob=sin(g.clock*30)*5*nudge
	var c=Vector2(W-88+wob,Hh-92)
	var hot=RED if full else GOLD
	draw_circle(c,66,INK,true,-1,true)
	draw_circle(c,61,Color("5b382f"),true,-1,true)
	if f>.01:
		# Crumbs slosh inside the round gauge.
		var h=60-120*f
		var tilt=clampf(-g.hero.vel.rotated(Vector3.UP,-g.hero.yaw).x*.9,-14,14)
		for i in 60:
			var x=i*2-59
			var low=sqrt(3600.0-x*x)
			var top=maxf(-low,h+x/60.0*tilt+2.5*sin(x*.09+g.clock*5))
			if top<low:draw_line(c+Vector2(x,top),c+Vector2(x,low),hot,2.4)
	draw_arc(c,58,-2.5,-1.2,20,Color(1,1,1,.35),5,true)
	pic("Pack",Rect2(c-Vector2(38,44),Vector2(76,76)))
	words(c+Vector2(0,50),"VOLL!" if full else "%d/%d"%[have,cap],22 if full else 18,PAPER,HORIZONTAL_ALIGNMENT_CENTER)

func hotbar(Hh):
	var s=g.s
	if s.tools==1:return
	var x=20.0
	var y=Hh-84
	for i in 12:
		if not s.tools&(1<<i):continue
		if i>=7 and i!=(g.tool if g.tool>=7 else best_ride()):continue
		var on=g.tool==i
		var r=Rect2(x,y-(8 if on else 0),62,62)
		pill(r,GOLD if on else Color(Color("fff0d0"),.86),INK,14,4)
		if i==0:
			for k in [-1,1]:pill(Rect2(r.position+Vector2(31+k*10-10,17),Vector2(20,28)),Color.WHITE,INK,6,3)
		else:pic("Tool"+str(i) if i<7 else "Kart"+str(i-7),r.grow(-5))
		words(r.position+Vector2(7,18),str(i+1) if i<7 else "X",14,PAPER,0,-1,5)
		x+=68
	words(Vector2(22,Hh-100),g.TOOLS[g.tool][0],18)

func best_ride():
	for i in range(11,6,-1):if g.s.tools&(1<<i):return i
	return -1

func context(Hh):
	if g.shop.open or help:return
	var y=Hh-(58 if g.s.tools<16 else 146)
	var p=g.hero.pos()
	var items=[]
	var c=g.carry.get(g.me())
	if g.lifted_by(g.me()):items=[["Leer","Freistrampeln"]]
	elif c!=null:items=[["LMT","Werfen"],["E","Absetzen"]]
	else:
		var i=g.loot.near(p+Vector3.UP,3.6)
		var pal=g.friend_near(p,3.2)
		if i>=0:items.append(["E",g.loot.KINDS[g.loot.list[i].kind][1]+" tragen"])
		elif pal:items.append(["E",g.pname(pal)+" hochheben"])
		elif g.at_home(p):items.append(["E","Mäusebau öffnen"])
		elif g.at_scale(p):items.append(["E","Mäusebau öffnen"])
		if pal and not g.at_home(p):items.append(["F","Boxen"])
		if items.is_empty():
			if g.hero.body.is_on_wall() and g.cheese.ray(p+Vector3.UP,-g.hero.cam.global_basis.z,3)!=null and g.hero.moving:items=[["Leer","Klettern"]]
			elif intro<25 or (g.s.tools==1 and g.s.money<1):items=[["LMT","Knabbern"],["RMT","Riesenbiss"],["R","Schnüffeln"]]
	if not items.is_empty():prompts(y,items)

func manual(W,Hh):
	draw_rect(Rect2(0,0,W,Hh),Color(.12,.06,.06,.55))
	var o=Vector2(W*.5-400,Hh*.5-265)
	pill(Rect2(o,Vector2(800,530)),PAPER,INK,28,6)
	words(o+Vector2(0,56),"So wird geknabbert",32,INK,HORIZONTAL_ALIGNMENT_CENTER,800,0)
	var rows=[["WASD","Laufen"],["Leer","Springen, an Wänden halten = klettern"],["Shift","Rennen"],["LMT","Graben oder Getragenes werfen"],["RMT","Riesenbiss (alle 5 Sekunden)"],["E","Tragen, Freunde hochheben, Laden öffnen"],["F","Boxen"],["R","Schnüffeln: zeigt Schätze und Nadelwärme"],["Q / C","Piepsen / Tanzen"],["1–7, X","Werkzeug wechseln, Fahrzeug"],["V","Ego- oder Verfolgerkamera"],["Tab, Esc","Freunde und Einstellungen"]]
	for i in rows.size():
		var x=o.x+36+(i%2)*372
		var y=o.y+84+int(i/2)*50
		var w=maxf(38,width(rows[i][0],16)+20)
		pill(Rect2(x,y,w,33),Color("ffdc7a"),INK,9,3)
		words(Vector2(x,y+22),rows[i][0],16,INK,HORIZONTAL_ALIGNMENT_CENTER,w,0)
		draw_multiline_string(FONT,Vector2(x+w+10,y+14 if width(rows[i][1],16)>345-w else y+22),rows[i][1],HORIZONTAL_ALIGNMENT_LEFT,350-w,16,2,INK)
	var tips="Grabt Tunnel, sammelt Schätze und findet in jedem Laib die goldene Nadel. Kommt die Katze: ab in den Tunnel oder stillhalten! Ihr Tatzenhieb sprengt übrigens den Käse auf."
	draw_multiline_string(FONT,o+Vector2(50,428),tips,HORIZONTAL_ALIGNMENT_CENTER,700,18,3,Color("a8452c"))
	words(o+Vector2(0,508),"H   Schließen",16,INK,HORIZONTAL_ALIGNMENT_CENTER,800,0)

func _unhandled_input(e):
	if g and g.playing and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_H and not g.shop.open:help=not help
