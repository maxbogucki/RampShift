extends SceneTree
var issues=0
func check(ok,title):
	if not ok:
		print("FAIL ",title)
		issues+=1
func _initialize():
	var p=preload("res://dispatch.gd").new()
	p.stage=4
	for rate in [12,30,60,90,144]:
		for weather in 6:
			p.weather=weather
			var s=p.create_shift()
			var dt=1./rate
			s.set_precision(true)
			var a=s.incoming
			check(s.loader_driving and s.weather==p.WEATHER[weather] and s.plan()[1]=="approach","Setup")
			check(not s.axis("dock",0.) and not s.axis("bridge",4.32),"Cannot bypass approach")
			s.update(dt)
			check(s.elapsed==0. and s.loader_yaw==-a.START,"Timer waits for input")
			s.action()
			for frame in range(rate*20):
				for j in ceili(dt*60):
					if s.incoming: s.update(dt/ceili(dt*60))
				if not s.incoming: break
			check(not s.incoming and s.collisions==0 and s.support()==0 and s.manual_dock() and s.loader.y==1. and absf(s.loader.x)<=.22 and s.loader_yaw==0 and not s.loader_driving and not s.assisted,"Assist to manual dock %d / %s"%[rate,s.weather])
			for i in 900:
				if s.loader.y<.05: break
				s.update(.016,1.,signf(s.loader.x) if absf(s.loader.x)>.014 else 0.)
			s.action()
			for i in 60: s.update(.016)
			check(s.support()==1 and s.loader==Vector2.ZERO,"Feet down")
	var s=p.create_shift()
	for i in 600: s.update(.016,1.)
	check(s.contact and s.collisions==1 and s.penalties==30 and s.incoming.failed!="","One impact")
	var time=s.elapsed
	s.action()
	check(s.elapsed==time and s.penalties==30 and not s.contact and s.loader_driving,"Retry keeps clock and contact penalty")
	s.action()
	for i in 90: s.update(.016)
	s.update(.016,0.,0.,true)
	check(not s.assisted,"Brake breaks assist")
	s.incoming.reset_line(s)
	check(s.penalties==80 and s.elapsed>time and s.weather=="Storm","Manual reset costs 50 and keeps flight")
	print("Loader arrival cases 30, errors ",issues)
	quit(1 if issues else 0)
