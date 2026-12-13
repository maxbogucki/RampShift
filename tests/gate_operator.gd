extends SceneTree
var errors=0
func check(ok,text):
	if not ok:
		print("FAIL ",text)
		errors+=1
func _initialize():
	var plan=preload("res://dispatch.gd").new()
	plan.stage=3
	plan.weather=5
	for fps in [15,30,60,120]:
		var dt=1./fps
		var s=plan.create_shift()
		s.set_precision(true)
		var manual=0
		var tasks=0
		for j in 125:
			if s.finished: break
			var action=s.plan()
			if action[1]=="bay":
				check(s.confirm_bay(s.BAYS[s.job]),"Choose assigned bay")
				continue
			if action[1]=="drive":
				for frame in 60*fps:
					var gap=action[2]-s.tug.x
					var brake=absf(gap)<.07
					var throttle=signf(gap)*minf(.56,sqrt(absf(gap)*3.05)/4.5)
					s.update(dt,throttle,0.,brake,false)
					if brake and s.speed==0: break
				continue
			if action[1]=="dock":
				for frame in 8*fps:
					var side=signf(s.loader.x) if absf(s.loader.x)>.015 else 0.
					var forward=(1. if s.loader.y>.05 else 0.) if s.job<6 else (-1. if s.loader.y<.86 else 0.)
					if side==0. and forward==0.: break
					s.update(dt,forward,side)
				manual+=1
			s.action()
			if s.busy!="":
				tasks+=1
				s.update(dt)
				var at=s.progress
				for i in 4: s.update(dt,0.,0.,false,false)
				check(s.progress==at and s.paused_actuator,"Deadman pause")
				for frame in 20*fps:
					if s.busy=="": break
					s.update(dt)
		print(fps," Hz   ",tasks," holds   ",manual," docks   ",s.report_seconds()," s   ",s.plan())
		check(s.finished and s.valid_load() and s.chocks==0 and s.cones==0 and manual==2 and s.penalties==0,"Manual gate turnaround")
	print("Gate failures ",errors)
	quit(1 if errors else 0)
