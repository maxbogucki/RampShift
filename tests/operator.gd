extends SceneTree
const Shift=preload("res://shift.gd")
var errors=0
func check(ok,label):
	if not ok:
		errors+=1
		print("FAIL ",label)
func _initialize():
	var s=Shift.new()
	s.toggle_operator()
	check(s.plan()[1]=="dock","Pre-position loader")
	var stops=0
	var drives=0
	for j in 130:
		if s.finished: break
		var action=s.plan()
		print(j," ",action," ",s.tug)
		if action[1]=="bay":
			check(not s.confirm_bay(s.BAYS[s.job]%3+1),"Wrong or occupied position refused")
			check(not s.transfer(s.job,"air"),"Unconfirmed transfer refused")
			check(s.confirm_bay(s.BAYS[s.job]),"Manifest position accepted")
			continue
		s.action()
		if action[1]=="drive":
			drives+=1
			check(not s.assisted,"Operator drive step must not use assist")
			for f in 1800:
				var gap=action[2]-s.tug.x
				var throttle=signf(gap)*(1.0 if absf(gap)>5.5 else .15)
				var brake=absf(gap)<.07
				s.update(1./60,0 if brake else throttle,0,brake,false)
				if brake and s.speed==0: break
			check(s.parked(),"Reached stop")
		elif s.busy!="":
			s.update(.06,0,0,false,true)
			var start=s.progress
			for f in 12: s.update(1./60,0,0,false,false)
			check(s.progress==start and s.paused_actuator,"Control release pauses")
			stops+=1
			for f in 900:
				s.update(1./60,0,0,false,true)
				if s.busy=="": break
	check(s.finished and s.valid_load(),"Complete load")
	check(drives>=8 and stops>25,"All manual driving and hydraulic holds exercised")
	check(s.collisions==0 and s.penalties==0,"No impacts or recovery")
	print("Operator complete ",s.finished," drive legs ",drives," hold cycles ",stops," time ",s.elapsed," failures ",errors)
	quit(0 if errors==0 else 1)
