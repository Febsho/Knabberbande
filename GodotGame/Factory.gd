extends RefCounted

const STEEL="92b6d2"
var materials={}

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

func tube(p,c,x,y,z,r,h,top=-1):
	var g=CylinderMesh.new()
	g.radial_segments=24
	g.bottom_radius=r
	g.top_radius=r if top<0 else top
	g.height=h
	return part(p,g,c,x,y,z)

func asset(p,key,at=Vector3.ZERO):
	var node=load("res://Models/"+key+".glb").instantiate()
	p.add_child(node)
	node.position=at
	for piece in node.find_children("*","MeshInstance3D",true,false):
		for prefix in ["RotorZ","RotorX","RotorY","Tire","Jaw"]:
			if piece.name.begins_with(prefix):piece.add_to_group(prefix)
	return node

func vehicle(p,i):
	var vehicle_node=asset(p,"Kart"+str(i))
	vehicle_node.name="Kart"
	return vehicle_node

func gear(paw,i):
	# Held tools hang on the right paw joint, tilted so the handle points up and forward.
	var hand=asset(paw,"Tool"+str(i),Vector3(.18,-.42,.3))
	hand.name="Hand"
	hand.rotation=Vector3(1.0,[0.0,1.47,1.38,-1.23,2.52,-1.21,0.6][i]*0.0,-.12)
	return hand

func hat(p,rank):
	var crown=asset(p,"Hat"+str(rank),Vector3(0,1.17,0))
	crown.name="Hat"
	return crown
