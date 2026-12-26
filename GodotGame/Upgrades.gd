extends Control

# Cumulative prices keep refunds exact regardless of the order of purchases.
const SPENT=[0,4,16,40,80,150]
const TITLES=["Stahlzähne","Fließband","Glücksbiss","Kurierdienst","Goldrausch","Schnellstart"]
const EFFECTS=["Abbau von Hand und im Fahrzeug","Leistung aller Maschinen","Chance auf dreifachen Abbau","Tempo und Platz für Nüsse","Dauer des regelmäßigen Goldrauschs","Wartezeit für die Spezialfähigkeit"]
const AMBER=Color("ffbf48")
const ICE=Color("96e1bf")
var game
var rows=[]
var reset
var last=[]
var flash=-1
var glow=0.0

static func cost(level):
	return SPENT[level+1]-SPENT[level]

func setup(g):
	game=g
	position=Vector2(18,80)
	size=Vector2(884,417)
	for i in 6:
		rows.append(g.widget(self,"",746,53+i*61,134,42,g.purchase.bind(1,i),"ffcb39",17))
	reset=g.widget(self,"Neu verteilen",714,0,166,35,g.refund,"fff8dc",15)
	reset.visible=not g.guest
	update_rows()

func update_rows():
	var levels=game.state[4]
	var values=levels+[game.points()]
	if values==last:return
	for i in 6:
		var level=levels[i]
		var b=rows[i]
		if not last.is_empty() and level>last[i]:
			flash=i
			glow=1.0
		b.disabled=not game.available(1,i)
		b.text="Max." if level==5 else "+   %d TP"%cost(level)
	last=values
	reset.disabled=not game.available(4,0)
	queue_redraw()

func _process(dt):
	if glow>0:
		glow=max(0.0,glow-dt*2.7)
		queue_redraw()

func value(i,rank):
	match i:
		0:return "%d %%"%(100+rank*40)
		1:return "%d %%"%(100+rank*80)
		2:return "%d %%"%(rank*10)
		3:return "+%d %% / %d"%[rank*12,6+rank]
		4:return "%d s"%(10+rank*3)
		_: return "%d s"%(16-rank*2)

func text_at(x,y,txt,sz,color):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)

func _draw():
	if not game:return
	text_at(6,24,"BANDE",15,ICE)
	text_at(86,25,"%d Talentpunkte verfügbar"%game.points(),20,AMBER)
	for i in 6:
		var level=game.state[4][i]
		var y=44+61*i
		draw_rect(Rect2(0,y,884,58),Color("493126").lerp(Color("386858"),glow if flash==i else 0.0))
		icon(i,Vector2(29,y+29))
		text_at(56,y+23,TITLES[i],18,Color.WHITE)
		text_at(56,y+44,EFFECTS[i],13,Color("efd8bc"))
		for j in 5:
			draw_rect(Rect2(328+23*j,y+24,18,10),AMBER if j<level else Color("805f49"))
		text_at(460,y+35,value(i,level),16,Color.WHITE)
		if level<5:
			text_at(565,y+35,"→",17,ICE)
			text_at(598,y+35,value(i,level+1),16,ICE)
		else:text_at(598,y+35,"Voll ausgebaut",15,AMBER)

func icon(i,p):
	draw_set_transform(p)
	match i:
		0:
			for k in [-1,1]:
				draw_rect(Rect2(k*7-6,-10,12,22),ICE)
				draw_line(Vector2(k*7-4,-6),Vector2(k*7+4,-6),Color.WHITE,2)
		1:
			for j in 8:
				draw_line(Vector2.UP.rotated(j*PI/4)*9,Vector2.UP.rotated(j*PI/4)*15,ICE,5)
			draw_arc(Vector2.ZERO,9,0,TAU,32,ICE,6,true)
		2:
			var star=PackedVector2Array()
			for j in 10:star.append(Vector2.UP.rotated(j*PI/5)*(16 if j%2==0 else 8))
			draw_colored_polygon(star,AMBER)
		3:
			for x in [-10,1]:
				draw_polyline(PackedVector2Array([Vector2(x,-10),Vector2(x+9,0),Vector2(x,10)]),ICE,4,true)
		4:
			for y in [-8,0,8]:
				draw_rect(Rect2(-12,y-3,24,6),AMBER)
		5:
			draw_arc(Vector2.ZERO,13,-1.2,3.8,36,ICE,3,true)
			draw_line(Vector2.ZERO,Vector2(6,-6),ICE,3)
			draw_line(Vector2.ZERO,Vector2(-6,0),ICE,3)
	draw_set_transform(Vector2.ZERO)
