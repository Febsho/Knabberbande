extends Node3D
# Everything that can be found, carried and thrown. The host simulates rigid bodies,
# guests follow the broadcast transforms.
enum {BURIED,LOOSE,HELD,GONE}
# model, German name, worth (times cheese value), scale, weight
const KINDS={
	"needle":["Needle","Goldene Nadel",350,.95,3.0],
	"gem":["Gem","Kristall",0,.8,.3],
	"bomb":["Bomb","Chilibombe",0,1.0,1.0],
	"button":["Button","Knopf",45,.9,1.0],
	"marble":["Marble","Murmel",60,1.1,1.2],
	"dice":["Dice","Würfel",75,1.0,1.2],
	"sock":["Sock","Verlorene Socke",90,1.0,1.0],
	"thimble":["Thimble","Fingerhut",110,1.0,1.4],
	"spoon":["Spoon","Silberlöffel",140,1.0,1.8],
	"duck":["Duck","Quietscheente",170,1.1,1.0],
	"coin":["Coin","Glücksmünze",220,1.0,1.8],
	"tooth":["Tooth","Goldzahn",300,1.0,1.6],
}
const COMMON=["button","button","marble","dice","dice","sock","thimble","spoon","duck","coin","tooth"]
var g
var list=[]

func clear():
	for it in list:if it.node:it.node.queue_free()
	list.clear()

func scatter(index,rng_seed):
	clear()
	var rng=RandomNumberGenerator.new()
	rng.seed=rng_seed*7+3
	# The needle hides in the deepest of several candidates.
	var best=Vector3.ZERO
	var depth=0.0
	for i in 5+index:
		var p=g.cheese.random_inside(rng,-3.0)
		var d=g.cheese.outline(g.cheese.shape,g.cheese.R,g.cheese.H,p)
		if d<depth and p.y>1.5:
			depth=d
			best=p
	add("needle",best,BURIED)
	for i in 9+index*3:add("gem",g.cheese.random_inside(rng,-1.1),BURIED)
	for i in 3+index:add("bomb",g.cheese.random_inside(rng,-1.6),BURIED)
	for i in 8+index*3:add(COMMON[rng.randi()%COMMON.size()],g.cheese.random_inside(rng,-1.8),BURIED)

func add(kind,p,mode=LOOSE):
	var def=KINDS[kind]
	var body=RigidBody3D.new()
	add_child(body)
	body.mass=def[4]
	body.collision_layer=2
	body.collision_mask=3
	body.continuous_cd=true
	body.contact_monitor=true
	body.max_contacts_reported=2
	body.freeze_mode=RigidBody3D.FREEZE_MODE_KINEMATIC
	var shape=CollisionShape3D.new()
	if kind in ["button","coin"]:
		shape.shape=CylinderShape3D.new()
		shape.shape.radius=.8
		shape.shape.height=.3
		shape.rotation.x=PI/2
	elif kind=="dice":
		shape.shape=BoxShape3D.new()
	elif kind in ["needle","spoon"]:
		shape.shape=CapsuleShape3D.new()
		shape.shape.radius=.3
		shape.shape.height=5.6 if kind=="needle" else 2.6
	else:
		shape.shape=SphereShape3D.new()
		shape.shape.radius=.55
	body.add_child(shape)
	var model=g.factory.asset(body,def[0])
	model.scale=Vector3.ONE*def[3]
	var phys=PhysicsMaterial.new()
	phys.bounce=.45 if kind in ["marble","duck"] else .2
	body.physics_material_override=phys
	body.position=p
	body.rotation=Vector3(p.x,p.y*2.1,p.z)
	body.freeze=true
	var it={"kind":kind,"model":model,"mode":mode,"node":body,"goal":p,"turn":body.quaternion,"fuse":0.0,"thrown":0,"age":0.0}
	list.append(it)
	set_mode(list.size()-1,mode)
	return list.size()-1

func set_mode(i,mode):
	var it=list[i]
	it.mode=mode
	it.node.visible=mode!=GONE
	it.node.freeze=mode!=LOOSE or g.guest
	it.node.collision_layer=2 if mode==LOOSE else 0
	it.node.collision_mask=3 if mode==LOOSE else 0
	if mode==LOOSE:
		it.age=0.0
		it.goal=it.node.position

func worth(kind):
	return KINDS[kind][2]*g.value()

func near(p,reach):
	var best=-1
	for i in list.size():
		var it=list[i]
		if it.mode==LOOSE and it.kind!="gem":
			var d=it.node.position.distance_to(p)
			if d<reach:
				reach=d
				best=i
	return best

func uncover(p,r):
	# Called by the host after a bite: exposed treasure breaks loose.
	for i in list.size():
		var it=list[i]
		if it.mode==BURIED and it.node.position.distance_to(p)<r+1.4 and not g.cheese.solid(it.node.position):g.unearth.rpc(i)

func pack():
	var out=[]
	for it in list:out.append([it.kind,it.node.position,it.mode])
	return out

func unpack(data):
	clear()
	for v in data:add(v[0],v[1],v[2])

func moving():
	var out=[]
	for i in list.size():
		var it=list[i]
		if it.mode==LOOSE and (not it.node.sleeping or it.age<2):out.append([i,it.node.position,it.node.quaternion])
	return out

func follow(data):
	for v in data:
		if v[0]<list.size():
			list[v[0]].goal=v[1]
			list[v[0]].turn=v[2]

func _process(dt):
	for i in list.size():
		var it=list[i]
		if it.mode==GONE or it.mode==BURIED:continue
		it.age+=dt
		if it.mode==LOOSE and g.guest:
			it.node.position=it.node.position.lerp(it.goal,1-exp(-dt*14))
			it.node.quaternion=it.node.quaternion.slerp(it.turn,1-exp(-dt*14))
		if it.kind=="bomb" and it.fuse>0:
			it.fuse-=dt
			it.model.scale=Vector3.ONE*(1+.12*sin(it.fuse*30))
			if randf()<dt*30:g.fx.burst(it.node.position+Vector3.UP,"ffb12b",2,4,.12,1.5)
		if it.kind=="gem" and it.mode==LOOSE and randf()<dt*2:g.fx.burst(it.node.position,"8ff3ff",1,2,.1,1.5)

func host_tick(dt):
	for i in list.size():
		var it=list[i]
		if it.mode==LOOSE:
			if it.node.position.y<-14:
				it.node.position=g.HOPPER+Vector3(randf_range(-4,4),9,-9)
				it.node.linear_velocity=Vector3.ZERO
			if it.kind=="gem" and it.age>.4:
				for id in g.players:
					if g.players[id].p.distance_to(it.node.position-Vector3.UP)<3.2:
						g.gem_found.rpc(i,id)
						break
				continue
			if it.kind=="bomb" and it.fuse>0:
				if it.fuse<=dt or (it.age>.15 and it.thrown and it.node.get_contact_count()>0):
					g.explode.rpc(i,it.node.position)
				continue
		if it.mode in [LOOSE,HELD] and it.kind!="bomb" and it.kind!="gem":
			var d=it.node.position-g.HOPPER
			if Vector2(d.x,d.z).length()<(7.0 if it.mode==HELD else 5.0) and d.y<11:g.sold.rpc(i,it.thrown)
