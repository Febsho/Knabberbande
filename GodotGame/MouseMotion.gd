extends RefCounted

var joints=[]
func bind(rig):
	for node in rig.find_children("*","MeshInstance3D",true,false):
		var p=node.position
		var part=""
		if abs(p.y-0.19)<0.02:part="foot"
		if abs(p.y-0.82)<0.02 and abs(p.x)>0.5:part="paw"
		if abs(p.y-2.34)<0.02:part="ear"
		if abs(p.y-1.93)<0.02 or abs(p.y-1.99)<0.02:part="eye"
		if abs(p.y-1.42)<0.02:part="tooth"
		if abs(p.z+0.65)<0.02:part="scarf"
		if part!="":joints.append([node,p,node.scale,part])

func pose(t,walk,bite,driving,holding):
	for j in joints:
		var mesh=j[0]
		var p=j[1]
		var k=sign(p.x)
		var step=sin(t)*k if walk and not driving else 0.0
		match j[3]:
			"foot":
				mesh.position=p+Vector3(0,0.22*max(0,step),0.3*step)
				mesh.rotation.x=0.46*step
			"paw":
				mesh.position=p+Vector3(0,0.12*abs(step),-0.22*step)
				if driving or (holding and k>0):
					mesh.rotation.x=-1.05
					mesh.position=p+Vector3(0,0.15,0.15)
				else:mesh.rotation.x=-step*0.68
			"ear":
				mesh.position.y=p.y+0.036*sin(t*0.4+k)+0.067*step
				mesh.rotation.z=k*0.12+step*0.15
			"eye":
				mesh.scale.y=j[2].y*clamp(abs(fmod(t,46)-2.5),0.04,1.0)
			"tooth":
				mesh.position.y=p.y-(0.085*abs(sin(t*1.8)) if bite else 0)
			"scarf":
				mesh.rotation.x=0.22*sin(t)+(-0.74 if walk else 0.0)
