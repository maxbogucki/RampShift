extends SceneTree
var errors=0
func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: errors+=1
func _initialize():
	for rate in [30,60,90,144]:
		for reaction in [0.,.15,.25]:
			var s=preload("res://shift.gd").new()
			var a=preload("res://approach.gd").new()
			a.start(s)
			var dt=1./rate
			for i in rate: a.tick(s,dt,0.,0.,false)
			var hand=0.
			var foot=0.
			for i in range(rate*22):
				if a.yaw>=-.054: hand+=dt
				if a.cue()=="Brake to park" or foot>0.: foot+=dt
				a.tick(s,dt,1.,1. if hand<=reaction else 0.,foot>reaction)
				if a.ready() or a.failed!="" or (a.speed==0. and foot>reaction): break
			print("Trial ",rate," ",reaction," ",a.rear," front ",a.front()," ",a.yaw," ",a.failed)
			check(a.ready() and not s.contact and s.lift==s.LOW and s.support()==0.,"Staged via turn and brake")
	var s=preload("res://shift.gd").new()
	var a=preload("res://approach.gd").new()
	a.start(s)
	for i in 600: a.tick(s,1./60.,1.,0.,false)
	check(a.failed!="" and s.contact and s.collisions==1 and a.speed==0.,"Missed turn stops once")
	a.start(s)
	a.yaw=0.
	a.rear=Vector2(0,10.5)
	for i in 140: a.tick(s,1./60.,1.,0.,false)
	check(a.failed=="Too close to aircraft" and a.front().y>=2.75,"Sill clearance")
	print("Approach issues ",errors)
	quit(1 if errors else 0)
