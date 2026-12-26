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

func asset(p,key,at=Vector3.ZERO):
	var node=load("res://Models/"+key+".glb").instantiate()
	p.add_child(node)
	node.position=at
	for piece in node.find_children("*","MeshInstance3D",true,false):
		for prefix in ["RotorZ","RotorX","Tire","Jaw"]:
			if piece.name.begins_with(prefix):piece.add_to_group(prefix)
	return node

func vehicle(p,i):
	var vehicle_node=asset(p,"Kart"+str(i))
	vehicle_node.name="Kart"
	return vehicle_node

func gear(p,i):
	var hand=asset(p,"Tool"+str(i),Vector3(0.82,0.87,0.43))
	hand.name="Hand"
	hand.rotation.z=-0.31
	return hand

func cache(p,i):
	var core=asset(p,"Core"+str(i))
	core.find_child("Gem_*",true,false).name="Gem"
	return core

func hat(p,rank):
	var crown=asset(p,"Hat"+str(rank),Vector3(0,2.52,0))
	crown.name="Hat"
	return crown
