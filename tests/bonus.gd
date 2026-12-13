extends "res://tests/contracts.gd"

func control(key,down):
	if mobile:
		var e=InputEventScreenTouch.new()
		e.index=["w","s","creep","brake","lift"].find(key)
		e.position=g.hud.buttons.get(key,Rect2()).get_center()
		e.pressed=down
		if down: check(g.hud.buttons.has(key),"Touch "+key)
		g.hud._input(e)
	else:
		input({"w":KEY_W,"s":KEY_S,"creep":KEY_SHIFT,"brake":KEY_SPACE,"lift":KEY_L}[key],down)

func frames(n):
	for tick in n: g._process(1./30.)

func enter():
	control("lift",true)
	control("lift",false)
	frames(22)
	check(chain.bonus.active and r.leg==r.FEED and not g.s.locks[0] and not r.release,"Deck ready")
	await shot("bonus-start-"+str(mobile))

func transfer(kind):
	var b=chain.bonus
	var cash=chain.bank
	var before=chain.pot
	var i=chain.index
	await enter()
	if failures: return
	for k in ["action","bridge","lift","reset","recover"]: g.command(k)
	check(chain.pot==before and b.active and r.leg==r.FEED,"No reroll")
	control("w",true)
	frames(15)
	var p=f.travel
	g.command("menu")
	frames(9)
	check(g.hud.interrupted and f.travel==p,"Pause freezes roller")
	control("w",false)
	g.command("continue_shift")
	frames(1)
	await shot("bonus-mid-"+str(i)+"-"+str(mobile))
	control("w",true)
	var threshold=.19 if kind=="recover" else -.025
	for n in 120:
		if kind=="hard" and b.impact: break
		if kind!="hard" and f.forecast(g.s)>=threshold: break
		frames(1)
	control("w",false)
	control("brake",true)
	frames(32)
	control("brake",false)
	print("After brake ",kind," ",f.travel-f.distance," ",b.seconds," ",b.overshot," ",b.impact)
	if kind!="clean":
		check(b.active and b.overshot and b.impact==(kind=="hard"),"Overshoot detected")
		await shot("bonus-over-"+kind+"-"+str(mobile))
		control("creep",true)
		control("s",true)
		for n in 60:
			if f.forecast(g.s)<.04: break
			frames(1)
		control("s",false)
		control("creep",false)
		control("brake",true)
		frames(12)
		control("brake",false)
	var delta=[200,300,400][i]
	if kind=="hard": delta=0
	if kind=="recover": delta=delta>>1
	print("Paid ",b.paid," balance ",chain.bank," pot ",chain.pot," error ",b.error," time ",b.seconds)
	check(not b.active and g.s.places[0]=="dispatch" and g.s.locks[0] and g.s.moving==-1,"Pallet locked")
	check(b.paid==delta and chain.pot==before+delta and chain.bank==cash+(delta if i==2 else 0),"Correct payout")
	g.command("lift")
	b.finish(g,f)
	check(not b.active and chain.pot==before+delta and chain.bank==cash+(delta if i==2 else 0),"No duplicate bonus")
	await shot("bonus-receipt-"+kind+"-"+str(mobile))

func run():
	g=load("res://play.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	f=g.freight
	r=f.relay
	chain=r.chain
	r.best[0]=27.
	r.clean_best[0]=28.
	f.best[0]=13.
	var previous=r.coach
	for touch in [false,true] if DisplayServer.get_name()!="headless" else [false]:
		mobile=touch
		if mobile:
			root.size=Vector2i(390,844)
			g.hud.touch_input=true
		await shot("bonus-grid")
		tap("crew")
		for i in 3:
			await shot("bonus-drive")
			await bend()
			await shot("bonus-offer-"+str(i)+"-"+str(mobile))
			check(chain.bonus.available(chain),"Optional transfer offered")
			await transfer(["clean","recover","clean"][i])
			if failures: break
			if i<2: tap("bridge")
		if failures: break
		check(chain.best>=2750 and chain.state==chain.BANKED,"Final delivery banked once")
		tap("recover")
		await shot("bonus-fresh")
		await bend()
		await shot("bonus-first")
		await transfer("hard")
		var bank=chain.bank
		var base=chain.pot
		tap("action")
		check(chain.bank==bank+base,"Hard stop protects delivery")
		await shot("bonus-bank")
		tap("board")
		check(r.best[0]==27. and r.clean_best[0]==28. and f.best[0]==13. and r.history[0].is_empty() and previous==r.coach,"Records isolated")
		g.command("rush")
	g.queue_free()
	await process_frame
	print("Roller bonus errors ",failures)
	quit(1 if failures else 0)
