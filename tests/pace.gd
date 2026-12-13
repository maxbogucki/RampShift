extends "res://tests/stress.gd"

func toggle():
	if mobile: check(g.hud.buttons.has("bay1"),"Touch comparison button")
	var k="bay1" if mobile else KEY_1
	input(k,true,mobile)
	input(k,false,mobile)
	frames(1)

func run():
	g=load("res://play.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	f=g.freight
	r=f.relay
	chain=r.chain
	var p=chain.drill.pace
	r.best[0]=25.
	chain.bank=75
	for touch in [false,true] if DisplayServer.get_name()!="headless" else [false]:
		mobile=touch
		if touch:
			root.size=Vector2i(390,844)
			g.hud.touch_input=true
		await shot("pace-grid")
		tap("crew")
		await shot("pace-choice")
		lesson()
		await shot("pace-before")
		toggle()
		check(not p.enabled,"Hide comparison")
		await shot("pace-off-"+str(touch))
		toggle()
		await bend()
		check(p.enabled and p.new_best==(not touch) and r.coach.clean,"Full run recorded")
		if failures: break
		var saved=p.best.duplicate(true)
		check(saved.split>0 and saved.split<saved.total and saved.mark.x>30.,"Split and braking recorded")
		print("Best ",saved.total," Gate ",saved.split," Brake ",saved.mark)
		await shot("pace-result-"+str(touch))
		tap("bridge")
		await shot("pace-ready-"+str(touch))
		check(p.position_at(0)==Vector2(12,15.4) and p.position_at(100)==Vector2(saved.points.back().x,saved.points.back().y),"Marker endpoints")
		control("w",true)
		frames(3)
		control("w",false)
		frames(26)
		check(p.position_at(g.s.elapsed).x>g.s.tug.x,"Marker leads slow run")
		await shot("pace-slow-"+str(touch))
		await bend()
		check(r.coach.clean and p.total>saved.total and p.split>saved.split and p.best==saved,"Slower finish retains previous best")
		await shot("pace-delta-"+str(touch))
		tap("recover")
		await shot("pace-section")
		check(not chain.drill.anchor.is_empty() and not g.hud.buttons.has("bay1"),"Section hides comparison")
		await bend()
		check(p.best==saved and p.points.is_empty(),"Section cannot update pace")
		await shot("pace-section-end")
		lesson()
		await shot("pace-paid-start")
		await bend()
		check(chain.state==chain.OFFER and p.best==saved and p.points.is_empty(),"Scored run isolated")
		await shot("pace-paid")
		var bank=chain.bank
		var earned=chain.pot
		tap("board")
		check(chain.bank==bank+earned and p.best==saved and r.best[0]==25.,"Only scored run banks")
		g.command("rush")
	g.queue_free()
	await process_frame
	print("Pace errors ",failures)
	quit(1 if failures else 0)
