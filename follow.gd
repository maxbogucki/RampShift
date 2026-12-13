extends RefCounted
# The platform operator looks at the active pallet. Move the gaze along
# the same track as the rollers, including the descent to the dolly.
var gaze=Vector3(-1.65,-.56,-2.42).normalized()

func target(s):
	var front=Vector3(-1.65,-.56,-2.42).normalized()
	if s.job>=6 or s.loader.y>.01: return front
	var i=s.moving if s.moving>=0 else s.job
	var position=s.pose(i)
	var z=position.z
	if s.busy=="lift" and not s.places.has("lift"):
		z=s.DECK.y
		position.y=s.lift
	if z<2.5: return front
	var away=Vector3(-2.17,position.y+.95-s.bridge-1.68,z-s.BRIDGE.y-.285)
	return front.slerp(away.normalized(),smoothstep(2.5,4.15,z))

func look(s,dt):
	var goal=target(s)
	var angle=gaze.angle_to(goal)
	if dt==0. or angle<.0001: gaze=goal
	else: gaze=gaze.slerp(goal,minf(1.-exp(-dt*10.),dt*3.4/angle)).normalized()
	return gaze
