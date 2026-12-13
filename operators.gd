extends RefCounted
# Seat and platform figures use the same uniform as the ground crew.
# Each pair of sleeves tracks a grip target and bends at the elbow.
const Worker=preload("res://marshaller.gd")
var clothes=preload("res://operator_kit.gd").new()
var driver
var loader
var arms=[]
var last_speed=0.
var lean=0.
var world

func build(scene):
	world=scene
	driver=Worker.new()
	driver.build(world,Vector3.ZERO,false)
	driver.reparent(world.tug,false)
	driver.rotation.y=PI/2
	driver.position=Vector3(.09,1.18,0)
	driver.torso.position.y=0.
	driver.torso.scale.y=.81
	driver.helmet.position=Vector3(0,.597,.062)
	driver.helmet.scale=Vector3(.96,.95,.96)
	driver.helmet.rotation.x=.04
	loader=Worker.new()
	loader.build(world,Vector3.ZERO,false)
	loader.reparent(world.stages[0],false)
	loader.position=Vector3(2.158,0,.195)
	loader.rotation.y=PI
	for person in [driver,loader]:
		for child in person.get_children():
			if child is MeshInstance3D and child.mesh is PlaneMesh: child.visible=false
		for part in person.find_children("*","GeometryInstance3D",true,false):
			part.layers=4 if person==driver else 8
		for arm in person.shoulders: arm.visible=false
	for leg in driver.legs: leg.visible=false
	for side in [-1,1]:
		var hip=Vector3(side*.118,.014,.055)
		var knee=Vector3(side*.159,-.02,.451)
		var boot=Vector3(side*.167,-.395,.603)
		segment(driver,hip,knee,.167,driver.navy)
		segment(driver,knee,boot,.138,driver.navy)
		world.shape(driver,boot+Vector3(0,0,.073),Vector3(.16,.126,.259),world.BLACK)
	for parent in [world.tug,world.stages[0]]:
		for k in [-1,1]:
			var socket=world.group(parent)
			var upper=world.shape(socket,Vector3.ZERO,Vector3.ONE,driver.navy,"round")
			var cuff=world.shape(socket,Vector3.ZERO,Vector3.ONE,driver.stripe,"round")
			var sleeve=clothes.make(socket,"jacket")
			var glove=clothes.make(socket,("rim" if parent==world.tug else "deck")+("L" if k<0 else "R"))
			# Only forearms and gloves should enter the first-person frame.
			for part in [upper,cuff]: part.layers=4 if parent==world.tug else 8
			arms.append([upper,cuff,sleeve,glove])

func segment(parent,a,b,width,color):
	var part=world.shape(parent,Vector3.ZERO,Vector3.ONE,color,"round")
	span(part,a,b,width)

func span(part,a,b,width):
	part.position=(a+b)*.5
	part.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	part.scale=Vector3(width,a.distance_to(b),width)

func reach(index,shoulder,hand,outward):
	var limb=arms[index]
	limb[3].position=hand
	if index<2:
		var normal=(hand-Vector3(.73,1.29,0)).normalized()
		var forward=Vector3.DOWN.rotated(Vector3.BACK,.82)
		limb[3].basis=Basis(forward.cross(normal),forward,normal)
	else:
		var forward=Vector3(0.,-.15,-1.).normalized()
		limb[3].basis=Basis(Vector3.RIGHT,forward,Vector3.RIGHT.cross(forward))

	# Solve the two-link arm to the wrist, so the cuff stays seated
	# when the palm follows the steering wheel instead of the forearm.
	var wrist=hand-limb[3].basis.y*.084
	var length=shoulder.distance_to(wrist)
	var aim=(wrist-shoulder)/length
	# The shoulder moves forward inside the jacket as the hand reaches
	# for the far edge of the wheel. Keep a small bend at full lock.
	var advance=clampf(length-.606,0.,.058)
	shoulder+=aim*advance
	length-=advance
	var perpendicular=(outward-aim*aim.dot(outward)).normalized()
	var upper=.348
	var lower=.264
	var along=(upper*upper-lower*lower+length*length)/(2.*length)
	var elbow=shoulder+aim*along+perpendicular*sqrt(maxf(0.,upper*upper-along*along))
	span(limb[0],shoulder,elbow,.146)
	span(limb[1],shoulder.lerp(elbow,.3),shoulder.lerp(elbow,.44),.15)
	span(limb[2],elbow,elbow+(wrist-elbow)/.758,.119)

func sync(s,dt):
	var accel=(s.speed-last_speed)/maxf(.016,dt)
	last_speed=s.speed
	lean=lerpf(lean,clampf(-accel*.014,-.055,.075),1.-exp(-dt*9.))
	driver.torso.rotation.x=lean
	driver.helmet.position.z=.062+.57*lean
	driver.helmet.rotation.y=lerp_angle(driver.helmet.rotation.y,.9 if s.speed<-.1 else s.steering*.36,1.-exp(-dt*4.))
	loader.helmet.rotation.y=lerp_angle(loader.helmet.rotation.y,1.34 if s.moving!=-1 else .55,1.-exp(-dt*3.))
	for index in 2:
		var k=2*index-1
		var a=s.steering*.51
		var rim=Vector3(.73,1.29,0)+Vector3(k*sin(a),0,k*cos(a)).rotated(Vector3.BACK,.82)*.215
		reach(index,Vector3(.132+lean*.49,1.584,k*.192),rim,Vector3(-.3,-1,k*.47))
		var press=.03*sin(PI*s.progress) if s.busy!="" else 0.
		var grip=Vector3(2.175+k*.163,1.141-press,-.392)
		reach(2+index,Vector3(2.158+k*.214,1.447,.16),grip,Vector3(k*.37,-1.,.2))
