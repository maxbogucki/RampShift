extends "res://approach.gd"
# The positioned loader belongs to this custom job. Its painted approach
# uses the same rear-axle arc as the school, without changing the weather.
var settling=0.
var source
var source_yaw
var destination
var braking=false

func stage(s):
	var weather=s.weather
	start(s)
	s.weather=weather
	s.contact=false
	s.assisted=false
	braking=false
	settling=0.

func at_start():
	return absf(rolled)<.01 and absf(yaw+START)<.001 and speed==0. and rear.distance_to(arc(START))<.01

func reset_line(s):
	if settling>0. or not s.started: return
	if failed=="" and not at_start(): s.penalties+=50
	stage(s)

func settle(s):
	source=s.loader
	source_yaw=yaw
	destination=Vector2(clampf(source.x,-.22,.22) if s.precision else 0.,1.)
	settling=1.
	s.assisted=true

func engage(s):
	if settling>0.: return
	if failed!="":
		reset_line(s)
	elif ready():
		settle(s)
	elif s.assisted:
		s.assisted=false
	elif at_start():
		wheel=1.
		s.assisted=true
	elif speed!=0.: braking=true

func advance(s,dt,gas,turn,brake):
	if settling>0.:
		s.elapsed+=dt
		settling=maxf(0.,settling-dt/1.6)
		var blend=1.-smoothstep(0.,1.,settling)
		var before=s.loader
		s.loader=source.lerp(destination,blend)
		s.loader_yaw=source_yaw*(1.-blend)
		s.loader_distance+=before.distance_to(s.loader)
		s.loader_turn=wheel*(1.-blend)
		s.jogging=true
		if settling==0.:
			s.loader=destination
			s.loader_driving=false
			s.jogging=false
			s.assisted=false
			s.incoming=null
		return
	if gas!=0 or turn!=0 or brake:
		s.started=true
		s.assisted=false
	if not s.started: return
	if failed!="":
		s.elapsed+=dt
		return
	if s.assisted:
		gas=1.
		turn=1. if yaw<-.054 else 0.
		brake=rear.y<=STOP+.49
	tick(s,dt,gas,turn,brake or braking)
	if speed==0.: braking=false
	if failed!="":
		s.penalties+=30
		s.assisted=false
	elif s.assisted and ready(): settle(s)

func label(s):
	if failed!="": return "Retry approach"
	if settling>0.: return "Lining up at the sill"
	if ready(): return "E    Hand off to docking"
	if s.assisted: return "E    Take control"
	if at_start(): return "E    Drive assist"
	return "E    Brake to stop" if speed!=0. else "Use arrows or W / S"
