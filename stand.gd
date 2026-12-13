extends RefCounted
const Worker=preload("res://marshaller.gd")
var ramp
var nose
var cones=[]
var chocks=[]

func build(scene):
	for item in scene.cone_set: cones.append(item)
	for item in scene.chock_set: chocks.append(item)
	ramp=Worker.new()
	nose=Worker.new()
	ramp.build(scene,Vector3.ZERO,false)
	nose.build(scene,Vector3.ZERO,false)

func sync(s):
	ramp.visible=s.arrival
	nose.visible=s.arrival
	if not s.arrival:
		for item in cones+chocks: item.position=Vector3.ZERO
		return
	# Cone stack starts at the painted edge. Space out the walk and
	# placement portions so the handler's feet stop before bending.
	var phase=s.cones*4.
	var n=mini(3,int(phase))
	var a=phase-n
	var walk=smoothstep(.0,.64,a)
	var lower=smoothstep(.64,.83,a)
	var bend=lower-smoothstep(.83,1.,a)
	var start=Vector3(-4.9,0,3.36) if n==0 else Vector3(-2.5,0,4.26+1.25*(n-1))
	var point=Vector3(-2.5,0,4.26+1.25*n)
	var stack=start.lerp(point,walk)
	var height=.425*smoothstep(.0,.21,phase)
	var stride=sin(walk*TAU*(2. if n==0 else 1.))
	var angle=atan2(point.x-start.x,point.z-start.z)
	var yaw=lerp_angle(PI/2,angle,sin(PI*walk))
	var reach=Vector3(sin(yaw),0,cos(yaw))*.45
	var worker=stack-reach
	ramp.carry(worker,yaw,bend,stride,phase>0. and phase<4.)
	for i in 4:
		var dest=Vector3(-2.5,0,4.26+i*1.25)
		var current=stack+Vector3.UP*(height+.115*(i-n))
		if i<n: current=dest
		elif i==n: current=current.lerp(dest,lower)
		else: current.y-=lower*.115
		cones[i].position=current-dest
	# Two separate chock blocks move from a common line outside the nose gear.
	var p=s.chocks
	var crossing=smoothstep(.36,.64,p)
	var x=-7.89+1.28*crossing
	var first=smoothstep(.062,.318,p)
	var second=smoothstep(.682,.938,p)
	var z=2.11-1.27*(first-crossing+second)+.33*sin(crossing*PI)
	var stoop=smoothstep(0.,.085,p)-smoothstep(.32,.4,p)+smoothstep(.6,.685,p)-smoothstep(.938,1.,p)
	var pacing=sin(TAU*first)+sin(TAU*crossing*2.)+sin(TAU*second)
	nose.carry(Vector3(x,0,z),PI-.82*sin(crossing*PI),stoop,.72*pacing,stoop>.12)
	for i in 2:
		var move=first if i==0 else second
		chocks[i].position=Vector3(0,.12*sin(PI*move),1.54*(1.-move))
