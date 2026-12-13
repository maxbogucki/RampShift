extends "res://tests/bonus.gd"

func run():
	g=load("res://play.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	f=g.freight
	r=f.relay
	chain=r.chain
	f.best[0]=17.
	r.best[0]=29.
	for touch in [false,true] if DisplayServer.get_name()!="headless" else [false]:
		mobile=touch
		if mobile:
			root.size=Vector2i(390,844)
			g.hud.touch_input=true
		await shot("optics-grid")
		tap("crew")
		await shot("optics-standard-"+str(mobile))
		var bank=chain.bank
		check(g.s.KG[0]==1620 and chain.base_pay()==300,"Express available")
		tap("bridge")
		await shot("optics-blue-"+str(mobile))
		check(g.s.train_mass()==1250 and g.s.IDS[0]=="OP 512" and g.s.packs[0]==1,"Blue cases aboard")
		check(chain.base_pay()==550 and chain.optics,"Premium shown")
		g.command("bay2")
		check(chain.base_pay()==700,"Wide premium")
		g.command("bay3")
		check(chain.base_pay()==850,"Shortcut premium")
		g.command("lift")
		g.command("bridge")
		check(chain.learning and not chain.optics and g.s.KG[0]==1620,"Lesson stays Express")
		g.command("lift")
		g.command("bay1")
		var event=InputEventJoypadButton.new()
		event.button_index=JOY_BUTTON_LEFT_SHOULDER
		event.pressed=true
		g.hud._input(event)
		frames(2)
		var current=g.s
		var braking=false
		for frame in 260:
			braking=braking or g.s.speed>=7.1
			r.advance(g,f,1./60.,0. if braking else 1.,0.,braking,true)
			if frame==10:
				g.command("bridge")
				check(current==g.s and chain.optics,"Load locked under throttle")
			if r.stopped(): break
		print(chain.note," peak ",r.peak_stress)
		check(chain.state==chain.LOST and chain.note.contains("Optics") and chain.pot==0,"Stress forfeits premium")
		await shot("optics-fail-"+str(mobile))
		tap("recover")
		check(chain.optics and r.peak_stress==0 and chain.bank==bank,"Clean retry")
		await shot("optics-retry")
		await bend()
		check(chain.state==chain.OFFER and chain.pot in [550,650],"Optics delivered")
		if failures: break
		await shot("optics-offer-"+str(mobile))
		var payout=chain.pot
		await transfer("clean")
		await shot("optics-lock")
		tap("action")
		check(chain.bank==bank+payout+200,"Bank once with roller bonus")
		await shot("optics-bank")
		tap("recover")
		check(not chain.optics and g.s.KG[0]==1620,"New chain restores Express")
		await shot("optics-return")
		await bend()
		check(chain.state==chain.OFFER and chain.pot in [300,400],"Express unchanged")
		await shot("optics-express")
		tap("board")
		check(chain.state==chain.OFF and f.best[0]==17. and r.best[0]==29.,"Records isolated")
		g.command("rush")
	g.queue_free()
	await process_frame
	print("Optics errors ",failures)
	quit(1 if failures else 0)
