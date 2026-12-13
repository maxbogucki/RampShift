extends SceneTree
const Shift=preload("res://shift.gd")
const Course=preload("res://course.gd")
var errors=0
func check(ok,name):
	print("PASS " if ok else "FAIL ",name)
	if not ok: errors+=1
func _initialize():
	for hz in [30.,60.,90.,144.]:
		for binary in [false,true]:
			var s=Shift.new()
			var c=Course.new()
			c.start(s)
			var peak=0.
			for frame in int(hz*40):
				var lateral=c.path(s.tug.x+4.5)-s.tug.y
				var err=atan2(lateral,4.5)-s.heading
				var turn=clampf(-err*1.65,-1,1)
				if binary: turn=signf(turn) if absf(err)>.025 else 0.
				var gas=.68 if s.tug.x<33. else .15
				var brake=s.tug.x>=35.6
				s.update(1./hz,gas,turn,brake)
				c.check_train(s)
				peak=maxf(peak,absf(s.heading))
				if c.parked(s) or c.reason!="": break
			print("Path ",hz," keys ",binary," ",s.tug," ",c.cleared," ",c.reason)
			check(c.parked(s) and s.collisions==0 and peak>.24,"Clean through all gates")
	var s=Shift.new()
	var c=Course.new()
	c.start(s)
	for i in 1000:
		s.update(.016,.8,0.)
		c.check_train(s)
		if c.reason!="": break
	check(c.reason=="Missed gate 2" and s.speed==0 and not c.parked(s),"Must steer through second gate")
	s=Shift.new()
	c.start(s)
	s.carts[3]=Vector2(-11.,14.35)
	c.check_train(s)
	check(c.reason=="Dolly 4 touched a cone","Rear dolly can clip gate")
	s=Shift.new()
	c.start(s)
	s.straighten(-9.)
	c.check_train(s)
	check(c.lookahead(s)<1. and c.lookahead(s)>0.,"Small lane correction at first gate")
	s.tug=Vector2(14.,18.)
	check(c.lookahead(s)==0.,"Straight ahead once centered")
	print("Course errors ",errors)
	quit(1 if errors else 0)
