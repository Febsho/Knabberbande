extends Control
const AMBER=Color("ffcf55")
const ICE=Color("9fe7cf")
const INK=Color("301f1b")
const PAPER=Color("fff9ed")
const FONT=preload("res://Fonts/Fredoka.ttf")
var g
var help=false
var chart=false
var font=FONT
var last_tool=0
var show_tool_until=0.0
var last_money=-1.0
var bounce=0.0

func label(p,s,n=18,c=PAPER,w=480,align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string_outline(font,p,s,align,w,n,6,Color("2a1816ed"))
	draw_string(font,p,s,align,w,n,c)

func centered(y,s,n=21,c=PAPER):
	label(Vector2(50,y),s,n,c,1180,HORIZONTAL_ALIGNMENT_CENTER)

func cheese(p):
	var wedge=PackedVector2Array([Vector2(-16,-1),Vector2(7,-13),Vector2(16,-6),Vector2(16,8),Vector2(-16,12),Vector2(-16,-1)])
	draw_set_transform(p,-.12)
	draw_colored_polygon(wedge,Color("ffad25"))
	draw_colored_polygon(PackedVector2Array([wedge[0],wedge[1],wedge[2]]),Color("ffe678"))
	draw_polyline(wedge,INK,3.8,true)
	draw_line(wedge[0],wedge[2],Color("be641b"),1.8,true)
	draw_circle(Vector2(-8,5),2.6,Color("ce651b"),true,-1,true)
	draw_circle(Vector2(7,1),3.7,Color("ce651b"),true,-1,true)
	draw_circle(Vector2(4,-8),2.1,Color("ffab27"),true,-1,true)
	draw_set_transform(Vector2.ZERO)

func prompts(items):
	var width=0.0
	for pair in items:
		width+=font.get_string_size(pair[0],0,-1,17).x+font.get_string_size(pair[1],0,-1,21).x+48
	var x=round((1280-width+23)*.5)
	for pair in items:
		var w=font.get_string_size(pair[0],0,-1,17).x+16
		var key=StyleBoxFlat.new()
		key.bg_color=PAPER
		key.set_border_width_all(2)
		key.border_width_bottom=4
		key.border_color=INK
		key.set_corner_radius_all(7)
		draw_style_box(key,Rect2(x,650,w,32))
		draw_string(font,Vector2(x,671),pair[0],HORIZONTAL_ALIGNMENT_CENTER,w,17,INK)
		label(Vector2(x+w+9,672),pair[1],21)
		x+=w+font.get_string_size(pair[1],0,-1,21).x+32

func _draw():
	if not g:return
	var s=g.state
	var money=g.fmt(s[2]).replace(".0 "," ").trim_suffix(".0")
	if g.page>=0:
		draw_rect(Rect2(0,0,1280,720),Color("21141199"))
		if g.page in [0,3]:
			centered(79,money+" Krümel     ·     "+str(s[7])+" Kerne",23,AMBER)
		if g.message_time>0 or g.page==0 or not g.linked:centered(662,g.tip.text,18)
		return
	if chart or help:
		draw_rect(Rect2(0,0,1280,720),Color("241715f2"))
		if chart:map_view()
		else:help_view()
		return
	if last_money>=0 and s[2]>last_money and bounce<g.clock:bounce=g.clock+.19
	last_money=s[2]
	var lift=sin(clamp((bounce-g.clock)/.19,0,1)*PI)*4
	cheese(Vector2(44,43-lift))
	label(Vector2(72,53),money,30)
	var cargo=g.cargo.get(g.multiplayer.get_unique_id(),0)
	if cargo:label(Vector2(27,83),"Nüsse  %d/%d"%[cargo,g.cargo_limit()],18)
	var near_cheese=s[0]<100 and g.pos.length()<g.radius()+12
	var at_home=g.at_base(g.pos)
	if near_cheese:
		var fraction=clamp(s[1]/g.hp(s[0]),0,1)
		centered(42,"%s   %d/100"%[g.SKINS[max(0,g.zone)],s[0]+1],21)
		draw_line(Vector2(520,58),Vector2(760,58),INK,12,true)
		if fraction>0:draw_line(Vector2(522,58),Vector2(522+236*fraction,58),AMBER,7,true)
	if g.gold or s[10]>0:
		centered(94 if near_cheese else 45,"Goldrausch  ×3" if g.gold else "Kernturbo",21,AMBER)
	var mid=Vector2(640,360)
	if g.eyes and g.tool<7:
		draw_circle(mid,3.4,INK)
		draw_circle(mid,2.1,PAPER)
	if g.crit_until>g.clock:label(mid+Vector2(18,-12),"×3",24,AMBER)
	if g.tool!=last_tool:
		last_tool=g.tool
		show_tool_until=g.clock+2.0
	if show_tool_until>g.clock:label(Vector2(29,680),g.TOOLS[g.tool],23)
	var offset=(g.BASE-g.pos).rotated(Vector3.UP,-g.yaw)
	if not at_home and (offset.length()>48 or cargo or g.message_time>0):
		var a=atan2(offset.x,-offset.z)
		draw_set_transform(Vector2(1241,664),a)
		var arrow=PackedVector2Array([Vector2(0,-14),Vector2(-10,10),Vector2(0,6),Vector2(10,10),Vector2(0,-14)])
		draw_colored_polygon(arrow,AMBER)
		draw_polyline(arrow,INK,3,true)
		draw_set_transform(Vector2.ZERO)
		label(Vector2(1080,670),"%d m"%round(offset.length()),19,PAPER,137,HORIZONTAL_ALIGNMENT_RIGHT)
	if s[0]>=100 or not g.linked:
		centered(667,g.tip.text)
		return
	if g.message_time>0 or (g.race_time>0 and not at_home):centered(615,g.tip.text,20,AMBER)
	if at_home:
		prompts([["E","Ausrüstung"],["B","Maschinen"],["T","Talente"]])
	elif g.pos.length()<=g.radius()+(4.2 if g.tool>=7 else 3.0):
		var what="Kern  %d %%"%int(s[9]*100/32) if g.target(g.pos)>=0 else "Knabbern" if g.tool==0 else "Abbauen"
		prompts([["LMT",what],["Shift",g.POWERS[g.tool] if g.tick>=g.game_time else "%d s"%ceil((g.game_time-g.tick)/10.0)]])
	elif g.ore_near(g.pos)>=0:
		if cargo<g.cargo_limit():prompts([["LMT","Nüsse sammeln"]])
		else:centered(672,"Tasche voll! Ab zum Mäusebau.")
	elif g.station_near(g.pos)>0:prompts([["E","Zum Mäusebau"]])
	elif g.clock<7:prompts([["Tab","Freunde"],["M","Karte"],["H","Hilfe"]])
	elif g.tool>=7:prompts([["X","Aussteigen"]])
func map_view():
	var o=Vector2(640,352)
	label(Vector2(48,67),"KÄSELAGER",26)
	label(Vector2(48,96),"M   Schließen",15)
	for r in [80,160,240,320]:draw_arc(o,r*0.93,0,TAU,128,Color("715342"),1.4,true)
	for k in range(-3,4):
		var length=sqrt(320*320-k*k*6400)*0.93
		for rot in [0,PI/2]:
			draw_line(o+Vector2(k*74.4,-length).rotated(rot),o+Vector2(k*74.4,length).rotated(rot),Color("463328"),1)
	draw_circle(o,g.radius()*0.93,AMBER)
	for i in 6:
		var v=g.pantry.station_pos[i]
		var p=o+Vector2(v.x,v.z)*0.93
		draw_line(o,p,Color("916d51"),1)
		draw_rect(Rect2(p-Vector2(5,5),Vector2(10,10)),ICE if i else AMBER)
		label(p+Vector2(10,-9),g.pantry.NAMES[i-1] if i else "Mäusebau",15)
	if g.state[0]<100:
		for i in 3:
			if g.state[8]&(1<<i):continue
			var core=g.pocket(i)
			var marker=o+Vector2(core.x,core.z)*0.93
			draw_circle(marker,7,INK)
			draw_circle(marker,5,Color("3bf6de"))
	for ore in g.pantry.deposits:
		if ore.visible:draw_circle(o+Vector2(ore.position.x,ore.position.z)*0.93,2.4,AMBER)
	for player in g.players.values():
		var p=player[0]
		draw_circle(o+Vector2(p.x,p.z)*0.93,4,ICE)
	var here=o+Vector2(g.pos.x,g.pos.z)*0.93
	draw_line(here,here+Vector2(0,-22).rotated(-g.yaw),PAPER,3)
	draw_circle(here,6,PAPER)
	label(Vector2(48,573),"TÜRKIS    Freie Kerne",16,Color("3bf6de"))
	label(Vector2(48,602),"GELB    Käse & Nüsse",16,AMBER)
	label(Vector2(48,631),"MINT    Stationen & Freunde",16,ICE)
	label(Vector2(48,660),"WEISS   Dein Standort",16)

func help_view():
	label(Vector2(210,108),"Steuerung",25,AMBER)
	var items=["WASD      Laufen oder fahren","MAUS      Umsehen","V      Ego- oder Verfolgerkamera","LMT / LEER      Abbauen","Q      Werkzeug     X      Ein- / aussteigen","SHIFT      Spezialfähigkeit","F      Hüpfen     R / G      Schubsen / Boxen","TAB      Freunde     M      Karte     ESC      Maus lösen","H      Hilfe schließen"]
	for i in items.size():label(Vector2(210,174+49*i),items[i],17)
	label(Vector2(680,175),"ABBAU",18,ICE)
	label(Vector2(680,212),"Knabbere am großen Laib in der Mitte.",17)
	label(Vector2(680,242),"Kristalladern geben Talentpunkte.",17)
	label(Vector2(680,306),"AUSSENPOSTEN",18,ICE)
	label(Vector2(680,343),"Sammle Haselnüsse für die Bande.",17)
	label(Vector2(680,373),"E am Außenposten bringt dich zur Basis.",17)
	label(Vector2(680,437),"MÄUSEBAU",18,ICE)
	label(Vector2(680,474),"Hier wird deine Fracht verkauft.",17)
	label(Vector2(680,504),"E Ausrüstung    B Maschinen    T Talente",17)
	label(Vector2(680,560),"N      Ton umschalten",16)
