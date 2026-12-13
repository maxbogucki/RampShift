extends SceneTree
const Crew=preload("res://crew.gd")
const Shift=preload("res://shift.gd")
func _initialize():
	var failures=0
	for mode in [Crew.LOADER,Crew.DRIVER,Crew.PAIR]:
		for flight in 6:
			var s=Shift.new(flight)
			var crew=Crew.new()
			crew.choose(mode,s)
			var signoffs=0
			for frame in 23000:
				if s.finished: break
				var dt=1./60
				var gas=0.
				var brake=false
				var a=s.plan(true)
				if a[1]=="drive" and s.busy=="":
					if mode==Crew.PAIR and not crew.signed_off and crew.previous=="drive":
						if crew.can_drive(s): failures+=1
						if crew.handoff(s): signoffs+=1
					if mode!=Crew.LOADER:
						var gap=a[2]-s.tug.x
						brake=absf(gap)<.065
						gas=signf(gap)*minf(.55,sqrt(absf(gap)*3.3)/4.5)
				elif mode!=Crew.DRIVER and s.parked() and s.busy=="":
					if a[1]=="bay": s.confirm_bay(s.BAYS[s.job])
					else: s.action()
				var input=crew.controls(s,dt,gas,0.,brake,true)
				s.update(dt,input[0],input[1],input[2],input[3])
			print("Crew ",mode," flight ",flight," ",s.plan()," legs ",crew.arrivals," handoffs ",signoffs," contacts ",s.collisions)
			if not s.finished or s.collisions>0 or not s.valid_load() or (mode==Crew.PAIR and signoffs==0): failures+=1
	print("Crew failures ",failures)
	quit(1 if failures else 0)
