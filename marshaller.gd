extends Node3D
# Visual signals for the game's driver. The crew stand is outside the tow lane.
var shoulders=[]
var legs=[]
var torso
var helmet
var elbows=[]
var phase=0.
var pose=0.
var look=0.
var sign_light
const Kit=preload("res://uniform.gd")
var stripe=Kit.TAPE
var navy=Kit.NAVY

func build(world,p,batons=true):
	world.add_child(self)
	position=p
	world.shade(self,0,0,.94,.77)
	var hips=world.group(self,Vector3(0,.91,0))
	torso=hips
	var kit=world.uniform_builder
	kit.part(hips,"vest")
	var head=world.group(self,Vector3(0,1.663,0))
	helmet=head
	kit.part(head,"head")
	for k in [-1,1]:
		world.bar(head,Vector3(.122*k,.036,0),Vector3(.125*k,.099,-.02),.013,navy)
	world.bar(head,Vector3(-.139,-.022,.005),Vector3(-.09,-.071,.133),.009,world.BLACK)
	world.bar(head,Vector3(-.09,-.071,.133),Vector3(-.039,-.067,.136),.017,world.BLACK)
	for k in [-1,1]:
		var leg=world.group(self,Vector3(.104*k,.915,0))
		legs.append(leg)
		leg.rotation.z=k*.098
		kit.part(leg,"trousers")
		var arm=world.group(self,Vector3(k*.226,1.447,0))
		shoulders.append(arm)
		kit.part(arm,"sleeve")
		var forearm=world.group(arm,Vector3(0,-.296,0))
		elbows.append(forearm)
		kit.part(forearm,"forearm")
		if batons: world.shape(forearm,Vector3(0,-.416,0),Vector3(.046,.246,.046),"ff550f+","round")
		if batons: world.halo(forearm,Vector3(0,-.441,0),.59,"ff6628",1.1)
	world.batch_rigid(head)

func signal_train(s,dt,waiting):
	var step=s.plan(true)
	var guiding=step[1]=="drive" and not waiting and s.busy==""
	var delta=s.tug-Vector2(position.x,position.z)
	rotation.y=lerp_angle(rotation.y,atan2(delta.x,delta.y),1.-exp(-dt*6.))
	phase+=dt*4.7
	var close=guiding and absf(step[2]-s.tug.x)<1.7
	var stop=s.contact or waiting or close
	pose=move_toward(pose,2.56 if stop else 1.46 if guiding else .25,dt*5.)
	for i in 2:
		var k=i*2-1
		shoulders[i].rotation.z=k*pose
		var motion=.51+.44*sin(phase) if guiding and not stop else .08
		elbows[i].rotation.x=-motion
		elbows[i].rotation.z=k*(.64 if stop else .23)

# The stand attendant carries the remaining stack and bends to place
# one marker at a time. Local +Z faces the loader.
func carry(location,heading,bend,stride,carrying):
	position=location
	rotation.y=heading
	torso.rotation.x=bend*.95
	helmet.position=torso.position+torso.basis.y*.75
	helmet.rotation.x=bend*.53
	for i in 2:
		var k=i*2-1
		legs[i].rotation.x=stride*.44*k
		shoulders[i].position=torso.position+torso.basis.y*.537+Vector3.RIGHT*k*.226
		shoulders[i].rotation.z=-k*.13 if carrying else k*.11
		shoulders[i].rotation.x=-.39+.3*bend if carrying else .27*stride*k
		elbows[i].rotation.x=-1.04+.86*bend if carrying else -.28
