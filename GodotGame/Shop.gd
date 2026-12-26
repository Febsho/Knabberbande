extends Control
# All menus: title, pause and friends, the mouse house shop and the end-of-loaf awards.
const FONT=preload("res://Fonts/Fredoka.ttf")
const INK=Color("3a1f1a")
const PAPER=Color("fff6e0")
const TABS=["Werkzeug","Fahrzeuge","Talente","Maschinen","Garderobe","Nächster Laib"]
var g
var open=false
var mode=""
var tab=0
var root
var seen=""
var body
var mirror
var ip_field

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	theme=Theme.new()
	theme.default_font=FONT
	theme.default_font_size=19
	g.icons.changed.connect(func():if open and mode in ["shop","results"]:seen="")

func box(c,border=INK,radius=18,thick=4,pad=10):
	var b=StyleBoxFlat.new()
	b.bg_color=c
	b.border_color=border
	b.set_border_width_all(thick)
	b.border_width_bottom=thick+(2 if thick else 0)
	b.set_corner_radius_all(radius)
	b.content_margin_left=pad
	b.content_margin_right=pad
	b.content_margin_top=pad*.5
	b.content_margin_bottom=pad*.5
	b.anti_aliasing_size=1.2
	return b

func panel(parent,r,c=PAPER,radius=28,thick=6):
	var p=Panel.new()
	parent.add_child(p)
	p.position=r.position
	p.size=r.size
	p.add_theme_stylebox_override("panel",box(c,INK,radius,thick))
	return p

func text(parent,r,s,n=19,c=INK,align=HORIZONTAL_ALIGNMENT_LEFT,outline=0):
	var l=Label.new()
	parent.add_child(l)
	l.position=r.position
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if r.size.y>n*1.9 else TextServer.AUTOWRAP_OFF
	l.horizontal_alignment=align
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER if r.size.y<=n*1.9 else VERTICAL_ALIGNMENT_TOP
	l.add_theme_font_size_override("font_size",n)
	l.add_theme_color_override("font_color",c)
	l.add_theme_constant_override("line_spacing",0)
	if outline:
		l.add_theme_constant_override("outline_size",outline)
		l.add_theme_color_override("font_outline_color",INK)
	l.mouse_filter=MOUSE_FILTER_IGNORE
	l.text=s
	l.size=r.size
	return l

func button(parent,r,s,action,c="ffc42e",n=20):
	var b=Button.new()
	parent.add_child(b)
	b.position=r.position
	b.size=r.size
	b.text=s
	b.focus_mode=FOCUS_NONE
	b.add_theme_font_size_override("font_size",n)
	var base=Color(c)
	b.add_theme_stylebox_override("normal",box(base,INK,16,4))
	b.add_theme_stylebox_override("hover",box(base.lightened(.25),INK,16,4))
	b.add_theme_stylebox_override("pressed",box(base.darkened(.12),INK,16,3))
	b.add_theme_stylebox_override("disabled",box(Color("d9c8ae"),Color("a08c7a"),16,3))
	for k in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:b.add_theme_color_override(k,INK)
	b.add_theme_color_override("font_disabled_color",Color("8a7564"))
	b.pivot_offset=r.size*.5
	b.mouse_entered.connect(func():
		if not b.disabled:
			g.sfx.play("click",null,1.4,-18)
			b.create_tween().tween_property(b,"scale",Vector2.ONE*1.04,.08))
	b.mouse_exited.connect(func():b.create_tween().tween_property(b,"scale",Vector2.ONE,.08))
	if action:b.pressed.connect(func():
		g.sfx.play("click",null,1,-8)
		action.call())
	return b

func image(parent,r,key,tint=Color.WHITE):
	var t=TextureRect.new()
	parent.add_child(t)
	t.position=r.position
	t.size=r.size
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture=g.icons.icon(key)
	t.modulate=tint
	t.mouse_filter=MOUSE_FILTER_IGNORE
	return t

func start(m,dim=.0):
	hide_all()
	open=true
	mode=m
	root=Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	root.mouse_filter=MOUSE_FILTER_STOP
	if dim>0:
		var d=ColorRect.new()
		d.color=Color(.13,.06,.07,dim)
		d.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		d.mouse_filter=MOUSE_FILTER_IGNORE
		root.add_child(d)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func centered(w,h):
	# 1280x720 layout space, kept in the middle on wide screens.
	var c=Control.new()
	root.add_child(c)
	c.set_anchors_preset(PRESET_CENTER)
	c.offset_left=-w*.5
	c.offset_top=-h*.5
	c.offset_right=w*.5
	c.offset_bottom=h*.5
	c.mouse_filter=MOUSE_FILTER_PASS
	c.pivot_offset=Vector2(w,h)*.5
	c.scale=Vector2.ONE*.9
	c.create_tween().tween_property(c,"scale",Vector2.ONE,.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return c

func hide_all():
	if root:root.queue_free()
	root=null
	body=null
	mirror=null
	ip_field=null
	open=false
	mode=""

func close():
	hide_all()
	if g.playing:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		g.throw_lock=.2

# ---------------------------------------------------------------- title and pause

func show_title(settings=false):
	start("title")
	var side=Control.new()
	root.add_child(side)
	side.set_anchors_preset(PRESET_CENTER_LEFT)
	side.offset_top=-360
	side.mouse_filter=MOUSE_FILTER_PASS
	var logo=text(side,Rect2(56,34,700,96),"Knabberbande",84,Color("ffc42e"),0,26)
	logo.pivot_offset=Vector2(0,50)
	logo.rotation=-.035
	text(side,Rect2(66,128,560,30),"Ein Käse. Acht Mäuse. Eine sehr große Katze.",21,PAPER,0,9)
	var farewell=g.get_tree().root.get_meta("farewell","")
	if farewell!="":
		text(side,Rect2(66,162,520,28),farewell,18,Color("ff9a86"),0,8)
		g.get_tree().root.remove_meta("farewell")
	if settings:
		options(panel(side,Rect2(56,196,440,412)),func():show_title())
		return
	var has=FileAccess.file_exists(g.path)
	button(side,Rect2(60,200,330,66),"Weiterknabbern" if has else "Losknabbern",g.enter,"ffc42e",28)
	var y=278
	if has:
		text(side,Rect2(404,200,330,66),"%s\nLaib %d  ·  %s Krümel"%[g.loaf_name(),g.s.loaf+1,g.fmt(g.s.money)],17,PAPER,0,7)
		button(side,Rect2(60,y,330,48),"Neues Spiel",ask_new.bind(side),"fff0d0")
		y+=58
	button(side,Rect2(60,y,330,48),"Mit Freunden: hosten",func():
		g.enter()
		g.host(),"8ee6b2")
	y+=58
	ip_field=field(side,Rect2(60,y,200,48),g.opts.ip,"IP des Hosts")
	button(side,Rect2(268,y,122,48),"Beitreten",func():
		g.opts.ip=ip_field.text
		g.save_opts()
		g.join(ip_field.text)
		text(side,Rect2(404,y,330,48),"Verbinde …",19,PAPER,0,7),"8ee6b2",18)
	y+=58
	button(side,Rect2(60,y,160,48),"Einstellungen",show_title.bind(true),"fff0d0",18)
	button(side,Rect2(230,y,160,48),"Beenden",g.quit,"fff0d0",18)
	# Dressing corner
	var card=Control.new()
	root.add_child(card)
	card.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	card.offset_left=-326
	card.offset_top=-440
	wardrobe(panel(card,Rect2(0,0,300,414)),Vector2(300,414))

func ask_new(side):
	var p=panel(side,Rect2(404,270,320,140))
	text(p,Rect2(20,14,280,52),"Deinen Spielstand wirklich überschreiben?",18)
	button(p,Rect2(20,78,136,44),"Ja, frisch",func():
		g.new_game()
		g.save()
		g.enter(),"ff8a6a",17)
	button(p,Rect2(166,78,134,44),"Lieber nicht",p.queue_free,"fff0d0",17)

func field(parent,r,value,hint):
	var f=LineEdit.new()
	parent.add_child(f)
	f.position=r.position
	f.size=r.size
	f.text=value
	f.placeholder_text=hint
	f.add_theme_stylebox_override("normal",box(Color.WHITE,INK,14,3))
	f.add_theme_stylebox_override("focus",box(Color(1,1,1,0),Color("ff8a2a"),14,3))
	f.add_theme_color_override("font_color",INK)
	f.add_theme_color_override("caret_color",INK)
	f.add_theme_color_override("font_placeholder_color",Color(INK,.5))
	f.add_theme_font_size_override("font_size",19)
	return f

func wardrobe(p,space):
	# Name, fur and a turning preview of your mouse.
	mirror=make_mirror(p,Rect2(10,58,space.x-20,space.y-150))
	var f=field(p,Rect2(18,16,space.x-36,42),g.opts.name,"Dein Name")
	f.max_length=14
	f.alignment=HORIZONTAL_ALIGNMENT_CENTER
	f.text_changed.connect(func(t):
		g.opts.name=t
		commit())
	for i in 8:
		var b=button(p,Rect2(22+(i%8)*32.5,space.y-84,30,30),"",func():
			g.opts.fur=i
			commit()
			dress_mirror(),["d9402e","20c6be","ffb322","9461da","2786ee","f9689b","81ba41","ff8223"][i])
		b.tooltip_text=g.FURS[i]
	button(p,Rect2(18,space.y-48,46,36),"<",hat_step.bind(-1),"fff0d0",18)
	button(p,Rect2(space.x-64,space.y-48,46,36),">",hat_step.bind(1),"fff0d0",18)
	var l=text(p,Rect2(66,space.y-48,space.x-132,36),"",17,INK,HORIZONTAL_ALIGNMENT_CENTER)
	mirror.label=l
	dress_mirror()

func hat_step(d):
	for i in g.HATS.size():
		g.opts.hat=posmod(g.opts.hat+d,g.HATS.size())
		if g.s.hats&(1<<g.opts.hat):break
	commit()
	dress_mirror()

func commit():
	g.save_opts()
	if g.playing:g.ask("dress",[g.opts.name,g.opts.fur,g.opts.hat])

func make_mirror(parent,r):
	var c=SubViewportContainer.new()
	parent.add_child(c)
	c.position=r.position
	c.size=r.size
	c.stretch=true
	c.mouse_filter=MOUSE_FILTER_IGNORE
	var v=SubViewport.new()
	v.own_world_3d=true
	v.transparent_bg=true
	v.msaa_3d=Viewport.MSAA_4X
	c.add_child(v)
	var cam=Camera3D.new()
	v.add_child(cam)
	cam.position=Vector3(0,2.0,8.4)
	cam.rotation.x=-.02
	cam.fov=32
	var env=Environment.new()
	env.background_mode=Environment.BG_CLEAR_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffeedd")
	env.ambient_light_energy=.65
	cam.environment=env
	for q in [[-38,-35,1.15],[-20,150,.6]]:
		var l=DirectionalLight3D.new()
		v.add_child(l)
		l.rotation_degrees=Vector3(q[0],q[1],0)
		l.light_energy=q[2]
	return {"view":v,"mouse":null,"anim":null,"label":null,"hop":0.0}

func dress_mirror():
	if not mirror:return
	if mirror.mouse:mirror.mouse.queue_free()
	mirror.mouse=g.factory.asset(mirror.view,"Mouse"+str(g.opts.fur))
	mirror.anim=preload("res://MouseRig.gd").new()
	mirror.anim.bind(mirror.mouse)
	mirror.anim.bump(5)
	var hat=g.opts.hat if g.s.hats&(1<<g.opts.hat) else 0
	if hat:g.factory.hat(mirror.anim.head,hat)
	if mirror.label:mirror.label.text=g.HATS[hat]
	mirror.hop=1.6

func _process(dt):
	if mirror and mirror.mouse:
		mirror.hop=maxf(0,mirror.hop-dt)
		mirror.mouse.rotation.y=.35*sin(g.clock*.9)
		mirror.anim.update(dt,{"speed":0.0,"grounded":true,"biting":false,"climbing":false,"tumble":false,"dance":mirror.hop>0,"carry":false,"driving":false,"holding":false,"pitch":0.0,"cower":false},Vector3.ZERO,mirror.mouse.rotation.y)
	if mode=="shop":
		if not g.at_home(g.hero.pos()) and not g.at_scale(g.hero.pos()):
			close()
			return
		var now=str([g.s.money>=0,int(g.s.money),g.s.gems,g.s.tools,g.s.ups,g.s.bots,g.s.hats,g.can_advance(),g.tool,g.opts.hat,tab])
		if now!=seen:
			seen=now
			fill()

func options(p,back):
	text(p,Rect2(26,16,380,40),"Einstellungen",27)
	var rows=[["Gesamtlautstärke","vol",0.0,1.0],["Musik","music",0.0,1.0],["Mausempfindlichkeit","sens",.3,2.5]]
	for i in 3:
		var v=rows[i]
		text(p,Rect2(28,66+i*70,300,28),v[0],18)
		var sl=HSlider.new()
		p.add_child(sl)
		sl.position=Vector2(28,96+i*70)
		sl.size=Vector2(380,26)
		sl.min_value=v[2]
		sl.max_value=v[3]
		sl.step=.01
		sl.value=g.opts[v[1]]
		sl.focus_mode=FOCUS_NONE
		sl.add_theme_stylebox_override("slider",box(Color("d9c8ae"),INK,8,3,5))
		sl.add_theme_stylebox_override("grabber_area",box(Color("ffc42e"),INK,8,3,5))
		sl.add_theme_stylebox_override("grabber_area_highlight",box(Color("ffd66a"),INK,8,3,5))
		sl.value_changed.connect(func(x):
			g.opts[v[1]]=x
			g.save_opts())
	button(p,Rect2(28,284,380,44),"Vollbild: "+("an" if g.opts.full else "aus"),func():
		g.opts.full=not g.opts.full
		g.save_opts()
		options_refresh(back),"fff0d0",18)
	button(p,Rect2(28,342,380,48),"Zurück",back)

func options_refresh(_back):
	if mode=="title":show_title(true)
	else:show_pause(true)

func show_pause(settings=false):
	start("pause",.45)
	var c=centered(820,470)
	var p=panel(c,Rect2(0,0,440,470))
	if settings:
		options(p,func():show_pause())
	else:
		text(p,Rect2(26,16,380,44),"Pause" if not g.online else "Freunde  %d/8"%g.players.size(),29)
		button(p,Rect2(28,70,384,54),"Weiterknabbern",close,"ffc42e",23)
		if g.online:
			var names=[]
			for id in g.profiles:names.append(g.pname(id))
			text(p,Rect2(30,134,380,56),("Verbunden als Gast: " if g.guest else "Du hostest auf UDP-Port 27844: ")+", ".join(names),17)
			button(p,Rect2(28,196,384,48),"Verbindung trennen",func():g.leave("Du hast die Runde verlassen."),"ff9a7a")
		else:
			button(p,Rect2(28,136,384,48),"Tür öffnen und hosten",func():
				g.host()
				show_pause(),"8ee6b2")
			ip_field=field(p,Rect2(28,196,230,48),g.opts.ip,"IP des Hosts")
			button(p,Rect2(268,196,144,48),"Beitreten",func():
				g.opts.ip=ip_field.text
				g.save_opts()
				g.join(ip_field.text)
				close(),"8ee6b2",18)
		text(p,Rect2(30,252,380,46),lan(),15,Color(INK,.75))
		button(p,Rect2(28,304,384,46),"Einstellungen",show_pause.bind(true),"fff0d0",18)
		button(p,Rect2(28,360,186,46),"Zum Titel",g.to_title,"fff0d0",18)
		button(p,Rect2(226,360,186,46),"Beenden",g.quit,"fff0d0",18)
		text(p,Rect2(28,414,384,34),"Dein Fortschritt wird automatisch gespeichert.",15,Color(INK,.7),HORIZONTAL_ALIGNMENT_CENTER)
	wardrobe(panel(c,Rect2(464,0,340,470)),Vector2(340,470))

func lan():
	if g.guest:return "Der Host verwaltet Geld, Käse und Spielstand."
	var out=[]
	for a in IP.get_local_addresses():
		if a.count(".")==3 and not a.begins_with("127.") and not a.begins_with("169.254."):out.append(a)
	return "Deine Adresse im Netzwerk: "+(", ".join(out.slice(0,2)) if not out.is_empty() else "nicht gefunden")

# ---------------------------------------------------------------- shop

func show_shop(which=-1):
	if which>=0:tab=which
	elif g.can_advance():tab=5
	elif tab==5:tab=0
	start("shop",.35)
	var c=centered(1080,620)
	panel(c,Rect2(0,34,1080,586))
	var sign_board=panel(c,Rect2(330,0,420,66),Color("2f8f7c"),20,5)
	text(sign_board,Rect2(0,4,420,54),"Mäusebau",32,PAPER,HORIZONTAL_ALIGNMENT_CENTER,8)
	button(c,Rect2(1008,14,56,54),"X",close,"ff8a6a",22)
	body=Control.new()
	c.add_child(body)
	body.position=Vector2(0,34)
	body.size=Vector2(1080,586)
	body.mouse_filter=MOUSE_FILTER_PASS
	seen=""

func fill():
	for n in body.get_children():n.queue_free()
	mirror=null
	for i in 6:
		var on=i==tab
		var b=button(body,Rect2(24+(8 if on else 0),50+i*66,186,56),TABS[i],func():
			tab=i,"ffc42e" if on else ("8ee6b2" if i==5 and g.can_advance() else "fff0d0"),19)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	var money=panel(body,Rect2(24,456,186,104),Color("5b382f"),18,4)
	image(money,Rect2(8,8,42,42),"Hat11")
	text(money,Rect2(54,8,126,40),g.fmt(g.s.money),24,Color("ffd84a"))
	image(money,Rect2(8,54,42,42),"Gem")
	text(money,Rect2(54,54,126,40),str(g.s.gems),22,Color("8ff3ff"))
	match tab:
		0:tools(0,7)
		1:tools(7,12)
		2:talents()
		3:machines()
		4:hats()
		5:order()

func note(s):text(body,Rect2(236,44,820,30),s,17,Color(INK,.8))

func card(i,cols,w,h,x0=234,y0=82):
	return panel(body,Rect2(x0+(i%cols)*(w+12),y0+int(i/cols)*(h+12),w,h),Color("fffdf4"),20,4)

func price(p,r,label,ok,action,icon="Hat11"):
	var b=button(p,r,"      "+label,action,"ffc42e",18)
	b.disabled=not ok
	image(b,Rect2(6,r.size.y*.5-15,30,30),icon,Color.WHITE if ok else Color(1,1,1,.5))
	return b

func tools(a,b):
	note("Werkzeuge gehören der ganzen Bande. Gewechselt wird mit 1 bis 7 oder dem Mausrad." if a==0 else "Einmal kaufen, alle fahren mit. X zum Ein- und Aussteigen.")
	var cols=4 if a==0 else 3
	var w=196.0 if a==0 else 265.0
	for i in range(a,b):
		var p=card(i-a,cols,w,224)
		var owned=g.s.tools&(1<<i)>0
		if i==0:
			for k in [-1,1]:panel(p,Rect2(w*.5+k*17-16,30,33,50),Color.WHITE,9,4)
		else:image(p,Rect2(w*.5-52,4,104,100),"Tool%d"%i if i<7 else "Kart%d"%(i-7))
		text(p,Rect2(8,102,w-16,26),g.TOOLS[i][0],19,INK,HORIZONTAL_ALIGNMENT_CENTER)
		text(p,Rect2(10,127,w-20,40),g.TOOL_INFO[i],14,Color(INK,.75),HORIZONTAL_ALIGNMENT_CENTER)
		if owned:
			var act=button(p,Rect2(12,176,w-24,38),"Aktiv" if g.tool==i else "Nehmen",func():
				if i>=7 and g.tool<7:g.last_hand=g.tool
				g.tool=i,"8ee6b2",18)
			act.disabled=g.tool==i
		else:price(p,Rect2(12,176,w-24,38),g.fmt(g.tool_price(i)),g.can_buy("tool",i),func():g.ask("buy",["tool",i]))
	if a==0:
		var p=card(7,cols,w,224)
		image(p,Rect2(w*.5-50,4,100,98),"Bomb")
		text(p,Rect2(8,102,w-16,26),"Chilibombe",19,INK,HORIZONTAL_ALIGNMENT_CENTER)
		text(p,Rect2(10,127,w-20,40),"Liegt vor dem Bau bereit. Werfen, wegrennen!",14,Color(INK,.75),HORIZONTAL_ALIGNMENT_CENTER)
		price(p,Rect2(12,176,w-24,38),g.fmt(g.bomb_price()),g.can_buy("bomb",0),func():g.ask("buy",["bomb",0]))

func talents():
	note("Talente wirken auf die ganze Bande.")
	for i in 6:
		var p=card(i,2,404,150)
		var level=g.s.ups[i]
		text(p,Rect2(20,10,360,30),g.UPS[i][0],22)
		text(p,Rect2(20,39,366,26),g.UPS[i][1],16,Color(INK,.75))
		for j in 5:panel(p,Rect2(20+j*30,74,26,18),Color("ffc42e") if j<level else Color("e6d6bc"),8,3)
		text(p,Rect2(180,68,210,28),effect(i,level),17,Color("b0501f"),HORIZONTAL_ALIGNMENT_RIGHT)
		if level>=5:text(p,Rect2(20,102,364,36),"Voll ausgebaut",18,Color("2f8f7c"),HORIZONTAL_ALIGNMENT_CENTER)
		else:price(p,Rect2(20,102,364,38),g.fmt(g.up_price(i)),g.can_buy("up",i),func():g.ask("buy",["up",i]))

func effect(i,n):
	var f=[func(l):return "%d"%round(80*pow(1.62,l)),func(l):return "+%d %%"%(l*9),func(l):return "+%d %%"%(l*7),func(l):return "%d %%"%(l*7),func(l):return "+%d %%"%(l*45),func(l):return "%d m"%(11+l*5)][i]
	return f.call(n) if n>=5 else f.call(n)+"  >  "+f.call(n+1)

func machines():
	note("Maschinen knabbern von allein und zahlen direkt in die Kasse. Höchstens fünf pro Sorte.")
	for i in 5:
		var p=card(i,3,265,236)
		var n=g.s.bots[i]
		image(p,Rect2(72,2,120,104),"Bot"+str(i))
		text(p,Rect2(8,106,249,28),g.BOTS[i][0],20,INK,HORIZONTAL_ALIGNMENT_CENTER)
		text(p,Rect2(8,134,249,24),"Biss %s alle %s s"%[str(g.BOTS[i][1]).replace(".",","),str(g.BOTS[i][2]).replace(".",",")],15,Color(INK,.75),HORIZONTAL_ALIGNMENT_CENTER)
		for j in 5:panel(p,Rect2(62+j*29,160,24,16),Color("ffc42e") if j<n else Color("e6d6bc"),8,3)
		if n>=g.MAX_BOTS:text(p,Rect2(12,186,241,38),"Volle Mannschaft",18,Color("2f8f7c"),HORIZONTAL_ALIGNMENT_CENTER)
		else:price(p,Rect2(12,186,241,38),g.fmt(g.bot_price(i)),g.can_buy("bot",i),func():g.ask("buy",["bot",i]))

func hats():
	note("Hüte kosten Kristalle. Die stecken tief im Käse.")
	for i in range(1,g.HATS.size()):
		var p=card(i-1,4,142,146)
		image(p,Rect2(33,2,76,74),"Hat"+str(i))
		text(p,Rect2(4,74,134,24),g.HATS[i],15,INK,HORIZONTAL_ALIGNMENT_CENTER)
		if g.s.hats&(1<<i):
			var on=g.opts.hat==i
			button(p,Rect2(10,102,122,34),"Absetzen" if on else "Aufsetzen",func():
				g.opts.hat=0 if on else i
				commit(),"8ee6b2" if not on else "fff0d0",15)
		else:price(p,Rect2(10,102,122,34),str(g.HAT_PRICE[i]),g.can_buy("hat",i),func():g.ask("buy",["hat",i]),"Gem")
	mirror_only()

func mirror_only():
	var p=panel(body,Rect2(856,82,200,462),Color("fffdf4"),20,4)
	mirror=make_mirror(p,Rect2(6,60,188,340))
	mirror.label=text(p,Rect2(6,410,188,34),"",18,INK,HORIZONTAL_ALIGNMENT_CENTER)
	text(p,Rect2(6,14,188,34),g.opts.name,20,INK,HORIZONTAL_ALIGNMENT_CENTER)
	for c in mirror.view.get_children():if c is Camera3D:c.fov=46
	dress_mirror()

func order():
	var next=g.cheese.spec(g.s.loaf+1)
	note("Für den nächsten Laib braucht ihr die goldene Nadel und müsst ein Drittel verputzen.")
	var p=panel(body,Rect2(234,82,822,462),Color("fffdf4"),24,4)
	image(p,Rect2(30,40,250,300),"Needle",Color.WHITE if g.s.needle else Color(.35,.25,.2,.55))
	text(p,Rect2(300,34,500,30),"Aktueller Laib",17,Color(INK,.7))
	text(p,Rect2(300,62,500,40),"%d.  %s"%[g.s.loaf+1,g.loaf_name()],28)
	text(p,Rect2(300,102,500,30),"%d %% verputzt  ·  Nadel %s"%[int(minf(100,g.cheese.eaten()/.94*100)),"geborgen" if g.s.needle else "noch versteckt"],18,Color("b0501f"))
	text(p,Rect2(300,160,500,30),"Danach",17,Color(INK,.7))
	text(p,Rect2(300,188,500,40),"%d.  %s"%[g.s.loaf+2,next[4]],28)
	text(p,Rect2(300,230,480,30),"Krümel sind dort ×%s wert"%str(snappedf(next[8],.1)).replace(".",","),18,Color("b0501f"))
	text(p,Rect2(300,276,490,60),"Alles in euren Rucksäcken wird beim Wechsel verkauft. Schätze, die noch im Käse stecken, bleiben zurück." if g.s.needle else "Schnüffelt mit R nach der Nadel. Je heißer die Spur, desto näher seid ihr dran.",17,Color(INK,.8))
	var b=button(p,Rect2(300,358,490,68),"Nächster Laib!" if g.can_advance() else ("Erst mehr Käse verputzen" if g.s.needle else "Erst die Nadel finden"),func():g.ask("next_loaf",[]),"ffc42e",26)
	b.disabled=not g.can_advance()

func show_results(done):
	if not g.playing:return
	start("results",.4)
	var c=centered(860,600)
	var p=panel(c,Rect2(0,0,860,600))
	text(p,Rect2(0,18,860,54),"Laib geschafft!",42,Color("ffc42e"),HORIZONTAL_ALIGNMENT_CENTER,14)
	text(p,Rect2(0,76,860,30),"%s  ·  %d %% verputzt  ·  %d:%02d Minuten"%[done[0],int(minf(100,done[1]/.94*100)),int(done[2]/60),int(done[2])%60],19,INK,HORIZONTAL_ALIGNMENT_CENTER)
	var rows=done[3]
	for i in rows.size():
		var v=rows[i]
		var q=panel(p,Rect2(60,120+i*76,740,68),Color("fffdf4"),18,4)
		image(q,Rect2(10,3,60,60),"Mouse"+str(v[1]))
		text(q,Rect2(84,6,300,30),v[0],21)
		text(q,Rect2(84,35,340,26),v[4],16,Color(INK,.75))
		text(q,Rect2(410,8,310,50),v[3],23,Color("b0501f"),HORIZONTAL_ALIGNMENT_RIGHT)
		q.modulate.a=0
		var tw=q.create_tween()
		tw.tween_interval(.25+i*.28)
		tw.tween_callback(func():g.sfx.play("coin",null,.9+i*.12,-8))
		tw.tween_property(q,"modulate:a",1.0,.15)
	button(p,Rect2(230,514,400,62),"Auf zu: "+g.loaf_name(),close,"ffc42e",22)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			if mode in ["shop","pause","results"]:close()
			elif g.playing:
				if g.hud.help:g.hud.help=false
				else:show_pause()
			get_viewport().set_input_as_handled()
		elif e.physical_keycode==KEY_TAB and g.playing:
			if open:close()
			else:show_pause()
			get_viewport().set_input_as_handled()
		elif e.physical_keycode==KEY_E and mode=="shop":
			close()
			get_viewport().set_input_as_handled()
