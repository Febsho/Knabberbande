extends Control
const AMBER=Color("ffbf48")
const ICE=Color("9fe7cf")
const INK=Color("321f19")
const PAPER=Color("fff9ed")
var g
var help=false
var chart=false
var font=ThemeDB.fallback_font

func label(p,s,n=16,c=PAPER,w=480,align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string_outline(font,p,s,align,w,n,4,Color("111521ae"))
	draw_string(font,p,s,align,w,n,c)

func plate(x,y,w,h):
	draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h-8),Vector2(x+w-8,y+h),Vector2(x,y+h)]),Color("321910d9"))

func cross(p,c,r):
	draw_line(p-Vector2(r,0),p+Vector2(r,0),c,2)
	draw_line(p-Vector2(0,r),p+Vector2(0,r),c,2)

func _draw():
	if not g:return
	if g.page>=0:
		draw_rect(Rect2(0,0,1280,720),Color("22100da8"))
		if g.page in [0,3]:label(Vector2(160,77),g.fmt(g.state[2])+" Krümel      /      "+str(g.state[7])+" Kerne      /      "+str(g.points())+" TP",19,AMBER,960,HORIZONTAL_ALIGNMENT_CENTER)
		label(Vector2(24,699),g.tip.text,15,PAPER,1232,HORIZONTAL_ALIGNMENT_CENTER)
		return
	if chart or help:
		draw_rect(Rect2(0,0,1280,720),Color("241715f2"))
		if chart:map_view()
		else:help_view()
		return
	var s=g.state
	var pct=clamp(s[1]/g.hp(s[0]),0,1)
	plate(26,26,276,66)
	draw_rect(Rect2(26,26,4,66),AMBER)
	label(Vector2(42,49),"%02d / 100    "%min(100,s[0]+1)+g.SKINS[g.zone].to_upper(),15)
	draw_rect(Rect2(42,60,243,6),Color("7d5847"))
	draw_rect(Rect2(42,60,243*pct,6),AMBER)
	label(Vector2(42,83),g.fmt(s[2])+" Krümel",13)
	label(Vector2(190,83),str(s[7])+" Kerne",13,ICE)
	label(Vector2(930,43),"BANDE   %d/8       [TAB]"%g.players.size(),15,PAPER,320,HORIZONTAL_ALIGNMENT_RIGHT)
	label(Vector2(930,65),"KARTE   [M]       HILFE   [H]",13,PAPER,320,HORIZONTAL_ALIGNMENT_RIGHT)
	var mid=Vector2(640,360)
	draw_circle(mid,3,INK)
	draw_circle(mid,1.9,PAPER)
	if g.crit_until>g.clock:
		label(mid+Vector2(18,-12),"×3",20,AMBER)
	var id=g.multiplayer.get_unique_id()
	var load_count=g.cargo.get(id,0)
	plate(26,626,246,66)
	label(Vector2(42,653),g.TOOLS[g.tool].to_upper()+("   [X]" if g.tool>=7 else "   [Q]"),18)
	label(Vector2(42,678),g.action_hud.text,14,AMBER)
	if load_count==0 and g.state[6]&0xf80:label(Vector2(36,613),"[X]   Aussteigen" if g.tool>=7 else "[X]   Einsteigen",16,ICE)
	if load_count>0:label(Vector2(36,613),"FRACHT   %d / %d"%[load_count,g.cargo_limit()],16,ICE)
	var offset=(g.BASE-g.pos).rotated(Vector3.UP,-g.yaw)
	var dist=offset.length()
	var a=atan2(offset.x,-offset.z)
	var p=Vector2(1140,663)
	draw_circle(p,19,Color("101929ce"))
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-13).rotated(a),p+Vector2(-8,9).rotated(a),p+Vector2(0,5).rotated(a),p+Vector2(8,9).rotated(a)]),AMBER)
	label(Vector2(1168,659),"BASIS",13)
	label(Vector2(1168,679),"%d m"%round(dist),16)
	var text=""
	if g.pos.length()<g.radius()+4:
		text="[LMT]  Käse abbauen"
		if g.target(g.pos)>=0:text="[LMT]  Kristallader    %d %%"%int(s[9]*100/32)
	elif g.at_base(g.pos):text="[E]  Ausrüstung      [B]  Maschinen      [T]  Talente"
	elif g.ore_near(g.pos)>=0:text="[LMT]  Nüsse sammeln" if load_count<g.cargo_limit() else "Fracht voll   /   Zur Basis"
	elif g.station_near(g.pos)>0:text="[E]  Rückkehr zum Mäusebau"
	elif g.pos.length()>315:text="Regalwand"
	elif g.clock<14:text="WASD   Laufen       V   Perspektive       M   Karte"
	if (g.race_time>0 and not g.at_base(g.pos)) or g.message_time>0 or s[0]==100 or not g.linked:text=g.tip.text
	if text!="":
		var width=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+38
		plate(640-width/2,648,width,39)
		label(Vector2(100,674),text,16,PAPER,1080,HORIZONTAL_ALIGNMENT_CENTER)
	if g.gold or s[10]>0:
		label(Vector2(390,49),"GOLDRAUSCH  ×3" if g.gold else "KERNTURBO",18,AMBER,500,HORIZONTAL_ALIGNMENT_CENTER)

func map_view():
	var o=Vector2(640,352)
	label(Vector2(48,67),"KÄSELAGER",26)
	label(Vector2(48,96),"[M]  Schließen",15)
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
	label(Vector2(48,631),"MINT    Stationen & Bande",16,ICE)
	label(Vector2(48,660),"WEISS   Dein Standort",16)

func help_view():
	label(Vector2(210,108),"FELDHANDBUCH    /    07",25,AMBER)
	var items=["WASD      Laufen oder fahren","MAUS      Umsehen","V      Ego- oder Verfolgerkamera","LMT / LEER      Abbauen","Q      Werkzeug     X      Ein- / aussteigen","SHIFT      Spezialfähigkeit","F      Hüpfen     R / G      Schubsen / Boxen","TAB      Bande     M      Karte     ESC      Maus lösen","H      Hilfe schließen"]
	for i in items.size():label(Vector2(210,174+49*i),items[i],17)
	label(Vector2(680,175),"ABBAU",18,ICE)
	label(Vector2(680,212),"Schürfe am Laib in der Lagermitte.",17)
	label(Vector2(680,242),"Kristalladern geben Talentpunkte.",17)
	label(Vector2(680,306),"AUSSENPOSTEN",18,ICE)
	label(Vector2(680,343),"Sammle Haselnüsse für die Bande.",17)
	label(Vector2(680,373),"E am Außenposten bringt dich zur Basis.",17)
	label(Vector2(680,437),"MÄUSEBAU",18,ICE)
	label(Vector2(680,474),"Hier wird deine Fracht verkauft.",17)
	label(Vector2(680,504),"E Ausrüstung    B Maschinen    T Talente",17)
	label(Vector2(680,560),"N      Ton umschalten",16)
