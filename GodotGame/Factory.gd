extends RefCounted

const RED="ed5143"
const INK="413449"
const GOLD="ffbd27"
const MINT="2dc6af"
const MILK="fff0c8"
const STEEL="92b6d2"
const WOOD="ac5332"
const RUBBER="30283e"
var materials={}

func pivot(p,x=0,y=0,z=0,key="Joint"):
	var o=Node3D.new()
	p.add_child(o)
	o.name=key
	o.position=Vector3(x,y,z)
	return o

func part(p,geo,c,x,y,z):
	var m=MeshInstance3D.new()
	p.add_child(m)
	m.mesh=geo
	m.position=Vector3(x,y,z)
	if not materials.has(c):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(c)
		mat.roughness=0.56
		if c==STEEL:mat.metallic=0.24
		materials[c]=mat
	m.material_override=materials[c]
	return m

func box(p,c,x,y,z,w,h,d):
	var g=BoxMesh.new()
	g.size=Vector3(w,h,d)
	return part(p,g,c,x,y,z)

func ball(p,c,x,y,z,w,h=-1,d=-1):
	var g=SphereMesh.new()
	g.radial_segments=16
	g.rings=9
	var m=part(p,g,c,x,y,z)
	m.scale=Vector3(w*2,(w if h<0 else h)*2,(w if d<0 else d)*2)
	return m

func tube(p,c,x,y,z,r,h,top=-1):
	var g=CylinderMesh.new()
	g.radial_segments=24
	g.bottom_radius=r
	g.top_radius=r if top<0 else top
	g.height=h
	return part(p,g,c,x,y,z)

func signboard(p,msg,x,y,z,size):
	var l=Label3D.new()
	p.add_child(l)
	l.text=msg
	l.font_size=56
	l.pixel_size=size
	l.outline_size=14
	l.outline_modulate=Color(INK)
	l.position=Vector3(x,y,z)
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	return l

func base(p):
	var b=pivot(p)
	tube(b,WOOD,0,0,0,4.6,0.2)
	tube(b,"ffcf81",0,0.11,0,4.4,0.06)
	for j in 16:
		var s=pivot(b)
		s.rotation.y=TAU*j/16
		box(s,MILK,0,0.16,4.08,0.96,0.04,0.21)
	var h=pivot(b,0,0,-2.8)
	box(h,WOOD,0,1.63,0,5.6,3.2,2.4)
	box(h,"f9a958",0,1.65,1.22,5.35,2.75,0.16)
	box(h,INK,0,1.93,1.34,4.42,1.76,0.12)
	for k in [-1,1]:
		box(h,WOOD,k*2.52,1.65,1.45,0.27,3.2,0.3)
		tube(h,GOLD,k*2.52,2.35,1.72,0.2,0.49)
		ball(h,MILK,k*2.52,2.35,1.76,0.21)
		ball(h,RED,k*1.94,4.23,0,0.83,0.87,0.38)
		ball(h,"ff9b94",k*1.94,4.23,0.21,0.61,0.63,0.25)
	for j in 11:
		var c=RED if j%2==0 else MILK
		box(h,c,(j-5)*0.56,3.6,0.47,0.56,0.28,3.72).rotation.x=0.23
		ball(h,c,(j-5)*0.56,3.13,2.25,0.29,0.31,0.16)
	box(h,WOOD,0,0.67,1.75,5.1,1.08,0.7)
	box(h,GOLD,0,1.24,1.79,5.5,0.16,0.95)
	for j in 5:
		tube(h,[MINT,GOLD,RED,STEEL,MILK][j],j*0.68-1.3,1.71,1.6,0.17,0.73)
		ball(h,STEEL,j*0.68-1.3,2.08,1.6,0.21)
	signboard(h,"BASTELBAU",0,4.37,1.5,0.0105)
	for k in [-1,1]:
		var f=pivot(b,k*3.48,0,0)
		tube(f,WOOD,0,2,0,0.085,4)
		ball(f,GOLD,0,4.1,0,0.2)
		box(f,MINT,k*0.57,3.38,0,1.14,0.98,0.09)
		ball(f,MILK,k*0.57,3.38,0.05,0.29,0.29,0.05)
	return b

func bit(p):
	for j in 6:
		var r=0.54-j*0.079
		tube(p,STEEL,0,j*0.27,0,r,0.4,r-0.09)
		tube(p,INK,0,j*0.27-0.13,0,r+0.025,0.08)
		ball(p,GOLD,r*sin(j*1.2),j*0.27,r*cos(j*1.2),0.065)

func vehicle(p,i):
	var body=pivot(p,0,0,0,"Kart")
	var paint=[RED,MINT,GOLD,"b581f4","458add"][i%5]
	ball(body,paint,0,0.78,0,1.18,0.65,1.42)
	box(body,INK,0,0.52,0,2,0.26,2.5)
	ball(body,MILK,0,1.15,-0.12,0.85,0.35,0.83)
	for k in [-1,1]:
		for z in [-0.74,0.76]:
			var w=pivot(body,k*1.04,0.51,z)
			w.add_to_group("tires")
			tube(w,RUBBER,0,0,0,0.53,0.43).rotation.z=PI/2
			tube(w,GOLD,k*0.22,0,0,0.34,0.1).rotation.z=PI/2
			for a in 5:
				ball(w,INK,k*0.29,0.21*sin(TAU*a/5),0.21*cos(TAU*a/5),0.06)
		ball(body,MILK,k*0.64,1.08,1,0.255)
		ball(body,INK,k*0.64,1.08,1.2,0.125)
		tube(body,INK,k*0.74,1.42,-0.92,0.13,0.99)
		tube(body,STEEL,k*0.74,1.89,-0.92,0.18,0.18)
	var socket=pivot(body,0,0.86,1.37)
	socket.rotation.x=PI/2
	var head=pivot(socket)
	head.add_to_group("rotors")
	tube(head,GOLD,0,0,0,0.64,0.28)
	match i:
		0: bit(head)
		1:
			for k in [-1,1]:
				box(head,STEEL,0,0.35,k*0.48,2.1,0.14,0.5)
				ball(head,RED,k,0.35,k*0.48,0.31)
		2:
			tube(head,MINT,0,0.55,0,0.33,1.1,0.9)
			tube(head,INK,0,1.12,0,0.78,0.04)
			for j in 6:ball(head,MILK,0.73*sin(j*PI/3),1.17,0.73*cos(j*PI/3),0.12)
		3:
			for k in 3:
				var fork=pivot(head,0,0.22,0)
				fork.rotation.y=TAU*k/3
				tube(fork,STEEL,0.46,0.3,0,0.2,1.3,0.03)
		4:
			ball(head,"7bf6ff",0,0.43,0,0.55)
			for j in 4:
				box(head,GOLD,0,0.4,0,1.88,0.16,0.14).rotation.y=j*PI/4
	return body

func gear(p,i):
	var hand=pivot(p,0.83,0.86,0.38,"Hand")
	hand.rotation.z=-0.28
	tube(hand,WOOD,0,0.37,0,0.09,1.8)
	for y in [-0.47,0.08,1.04]:
		tube(hand,GOLD,0,y,0,0.13,0.13)
	var top=pivot(hand,0,1.28,0)
	match i:
		1:
			ball(top,STEEL,0,0,0,0.23,0.22,0.53)
			for k in [-1,1]:
				tube(top,STEEL,0,-0.095,k*0.57,0.19,0.64,0.015).rotation.x=k*2.01
		2:
			ball(top,MINT,0,0,0,0.36,0.32,0.6)
			for k in [-1,1]:
				tube(top,RED,0,0,k*0.54,0.49,0.22).rotation.x=PI/2
		3:
			box(top,STEEL,0,0,0,0.25,1.14,0.87)
			for j in 4:
				for k in [-1,0,1]:ball(top,INK,0.14,j*0.24-0.34,k*0.23,0.073)
		4:
			top.rotation.x=PI/2
			var spin=pivot(top)
			spin.add_to_group("rotors")
			bit(spin)
			spin.scale=Vector3.ONE*0.7
		5:
			top.rotation.z=PI/2
			var spin=pivot(top)
			spin.add_to_group("rotors")
			tube(spin,STEEL,0,0,0,0.69,0.12)
			for j in 12:
				var blade=pivot(spin)
				blade.rotation.y=j*PI/6
				box(blade,MILK,0,0,0.69,0.18,0.13,0.23).rotation.y=0.6
			ball(spin,RED,0,0,0,0.25)
		6:
			ball(top,"7ef8ff",0,0,0,0.45)
			for j in 5:
				tube(top,GOLD,0.45*cos(j*TAU/5),0,0.45*sin(j*TAU/5),0.095,1.2,0.01)
	return hand

func cache(p,i):
	var c=pivot(p)
	ball(c,INK,0,0,0,1.08,0.96,0.28)
	ball(c,"b95413",0,0,0.1,0.97,0.84,0.26)
	var gem=pivot(c,0,0,0.55,"Gem")
	var color=[MINT,"ff7495","77dfff"][i]
	tube(gem,color,0,0.13,0,0.49,0.48,0.24)
	tube(gem,color,0,-0.33,0,0.01,0.47,0.49)
	ball(gem,MILK,0.25,0.16,0.28,0.11)
	return c

func hat(p,rank):
	var crown=pivot(p,0,2.52,0,"Hat")
	if rank==1:
		ball(crown,GOLD,0,0,0,0.59,0.4,0.59)
		tube(crown,WOOD,0,0,0,0.64,0.09)
		ball(crown,INK,0,0.13,0.49,0.22)
		ball(crown,MILK,0,0.13,0.56,0.18)
	elif rank==2:
		tube(crown,MILK,0,0.24,0,0.46,0.5)
		for j in 6:
			ball(crown,MILK,0.34*sin(j*TAU/6),0.51,0.34*cos(j*TAU/6),0.32)
		ball(crown,MILK,0,0.62,0,0.34)
	elif rank==3:
		tube(crown,INK,0,0,0,0.66,0.11)
		tube(crown,INK,0,0.42,0,0.43,0.88,0.55)
		tube(crown,RED,0,0.21,0,0.49,0.19)
	else:
		tube(crown,GOLD,0,0.09,0,0.52,0.22)
		for j in 7:
			var a=j*TAU/7
			tube(crown,GOLD,0.4*sin(a),0.32,0.4*cos(a),0.21,0.43,0.02)
			ball(crown,RED if j%2 else MINT,0.4*sin(a),0.53,0.4*cos(a),0.085)
