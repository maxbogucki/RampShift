extends SceneTree
var failures=0
func _initialize(): call_deferred("run")
func check(ok,message):
	print("PASS " if ok else "FAIL ",message)
	if not ok: failures+=1
func run():
	var game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var scene=game.world
	var s=game.s
	var error=0.
	var lengths=0.
	for i in 31:
		s.lift=lerpf(s.LOW,s.HIGH,i/30.)
		s.bridge=lerpf(s.HIGH,3.55,i/30.)
		scene.sync(s,0)
		for arm in scene.arms:
			var a=arm[0]
			var b=arm[6]
			var lower=a.position-a.basis.z*(-arm[4])*.5
			var joint=a.position+a.basis.z*(-arm[4])*.5
			var other=b.position-b.basis.z*(-arm[4])*.5
			var top=b.position+b.basis.z*(-arm[4])*.5
			lengths=maxf(lengths,absf(a.basis.z.length()-arm[5]))
			lengths=maxf(lengths,absf(b.basis.z.length()-arm[5]))
			error=maxf(error,absf(lower.y-.49))
			error=maxf(error,absf(top.y-scene.stages[arm[1]].position.y+.29))
			error=maxf(error,absf(joint.y-other.y))
			error=maxf(error,absf(joint.z+other.z-2*arm[2]))
	check(error<.001 and lengths<.001,"Scissor endpoint and length errors below 1 mm over 31 positions")
	var rotations=[]
	for wheel in scene.wheels: rotations.append(wheel.rotation.z)
	s.speed=1.
	scene.sync(s,.1)
	var travel=0.
	for i in scene.wheels.size():
		var wheel=scene.wheels[i]
		travel=maxf(travel,absf((wheel.rotation.z-rotations[i])*wheel.position.y+.1))
	check(travel<.001 and scene.wheels.size()==20,"Tug and dolly tires roll by their own radii")
	check(scene.loader_wheels.size()==8 and scene.loader_wheels[0].rotation.z==0,"Stationary loader tires stay parked")
	s.steering=1.
	var left=scene.running_gear[0][0]
	var right=scene.running_gear[0][2]
	var delta=left.rotation.z-right.rotation.z
	scene.sync(s,.1)
	check(scene.driver_wheels[0].rotation.y>scene.driver_wheels[1].rotation.y,"Inside steer tire turns more sharply")
	check(left.rotation.z-right.rotation.z>delta,"Outside rear tire rolls farther")
	var pin=scene.tethers[0].scale.x
	for i in 50:
		s.drive(1./60,.45,-.34,false)
		scene.sync(s,1./60)
	check(absf(scene.tethers[0].scale.x-pin)<.001,"Rendered tug drawbar has constant length")
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
