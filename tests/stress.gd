extends "res://tests/bonus.gd"

func lesson():
	control("lift",true)
	control("lift",false)
	frames(3)

func turn_input(down):
	if not mobile:
		press("d",down,false)
		return
	var e=InputEventScreenTouch.new()
	e.index=6
	e.pressed=down
	e.position=g.hud.buttons.get("d",Rect2()).get_center()
	g.hud._input(e)

func overload(turn):
	control("w",true)
	control("creep",true)
	frames(107)
	if turn:
		turn_input(true)
	else:
		control("w",false)
		control("brake",true)
	frames(16)
	if turn:
		turn_input(false)
		control("w",false)
	else: control("brake",false)
	control("creep",false)
	print(chain.drill.summary()," ",chain.note," ",g.s.tug)
	check(r.stopped() and chain.drill.peak>=.30,"Load limit reached")
	check(chain.drill.cause==("Turn" if turn else "Braking"),"Peak identified")

func run():
	g=load("res://play.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	f=g.freight
	r=f.relay
	chain=r.chain
	var d=chain.drill
	chain.bank=123
	chain.best=100
	r.best[0]=24.
	for touch in [false,true] if DisplayServer.get_name()!="headless" else [false]:
		mobile=touch
		if mobile:
			root.size=Vector2i(390,844)
			g.hud.touch_input=true
		await shot("stress-grid")
		tap("crew")
		await shot("stress-start-"+str(mobile))
		tap("bridge")
		await shot("stress-optics")
		frames(3)
		overload(false)
		check(chain.state==chain.LOST,"Scored incident")
		await shot("stress-lost-"+str(mobile))
		lesson()
		if failures: break
		var anchor=d.anchor
		check(d.previous.x>anchor.pos.x and anchor.gates.size()==5,"Peak ahead of restart")
		frames(40)
		check(d.active and r.waiting and g.s.tug==anchor.pos and g.s.speed>2. and g.s.elapsed==0,"Rolling start frozen")
		await shot("stress-section-"+str(mobile))
		control("w",true)
		frames(15)
		g.command("menu")
		var frozen=g.s.tug
		frames(10)
		g.command("recover")
		check(g.hud.interrupted and g.s.tug==frozen,"Pause blocks retries")
		g.command("continue_shift")
		control("w",false)
		frames(2)
		await shot("stress-resumed")
		tap("recover")
		check(g.s.carts==anchor.carts and g.s.angles==anchor.angles and r.cleared==anchor.gates and g.s.tug==anchor.pos,"Retry exact train")
		frames(2)
		for frame in 200:
			r.advance(g,f,1./30.,1. if g.s.tug.x<32. else 0.,0.,false,false)
			if r.stopped(): break
		check(chain.state==chain.LESSON and d.peak==0.,"Coasted past target without stress")
		await shot("stress-coast")
		tap("recover")
		check(g.s.tug==anchor.pos and d.previous.x>g.s.tug.x,"Repeat section after zero-stress miss")
		await shot("stress-reset")
		tap("bridge")
		await shot("stress-full")
		frames(2)
		overload(true)
		check(chain.state==chain.LESSON and not chain.bonus.available(chain),"Unscored turn")
		await shot("stress-turn-"+str(mobile))
		tap("recover")
		frames(2)
		await shot("stress-retry")
		await bend()
		check(chain.state==chain.LESSON and r.coach.clean and d.peak<.30,"Corrected bend")
		check(chain.pot==0 and chain.best==100 and chain.bank==123 and r.best[0]==24.,"No award or record")
		await shot("stress-clean-"+str(mobile))
		lesson()
		check(not d.active and g.s.tug.x==12. and g.s.speed==0 and r.cleared.max()==0,"Scoring starts fresh")
		await shot("stress-scored")
		lesson()
		check(d.active and d.anchor.is_empty(),"Direct practice")
		await shot("stress-exit")
		tap("board")
		check(not d.active and chain.state==chain.OFF and not r.on,"Exit clears practice")
		g.command("rush")
	g.queue_free()
	await process_frame
	print("Stress errors ",failures)
	quit(1 if failures else 0)
