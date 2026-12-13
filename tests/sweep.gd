extends "res://tests/diversion.gd"

func lesson():
	press("lift",true,mobile)
	press("lift",false,mobile)
	g._process(.05)

func attempt(correct,ticks=133):
	var s=g.s
	var w=chain.sweep
	var warned=false
	var before=w.forecast_count
	var dt=1./30. if chain.learning else 1./60.
	var observed=0.
	var first_hit=0.
	var intervention=-1
	var expected=3 if ticks==128 else 1
	await shot("approach-"+str(mobile))
	press("w",true,mobile)
	press("d",true,mobile)
	for j in 820:
		if j==ticks: press("d",false,mobile)
		if j==279: press("a",true,mobile)
		if j==299: press("a",false,mobile)
		if j==716:
			press("w",false,mobile)
			press("brake",true,mobile)
		if intervention==j: press("a",true,mobile)
		if intervention>=0 and j==intervention+7: press("a",false,mobile)
		g._process(dt)
		if j==59:
			check(absf(s.elapsed-1.)<.001,"Physics cadence")
			g.command("lift")
			check(s==g.s,"Cannot switch during motion")
		if j>=299 and w.body==expected and not warned and w.side==(-1 if ticks<129 else 1):
			warned=true
			observed=s.elapsed
			first_hit=observed+w.seconds
			if correct: intervention=j+18
			print("Warning ",w.vehicle()," ",w.gate," ",w.instruction()," at ",observed," predicts ",first_hit)
			check(w.seconds>.8 and w.instruction()==("Aim right" if ticks<129 else "Aim left"),"Early directional cue")
			var snapshot=var_to_bytes([s.tug,s.heading,s.carts,s.angles,s.places,s.KG,s.speed,s.steering,s.contact,s.collisions,r.cleared,chain.diversion.cleared])
			w.predict(f,s,1.,false)
			check(snapshot==var_to_bytes([s.tug,s.heading,s.carts,s.angles,s.places,s.KG,s.speed,s.steering,s.contact,s.collisions,r.cleared,chain.diversion.cleared]),"Ghost isolated")
			await shot("sweep-"+str(ticks)+"-"+str(mobile))
		if r.stopped(): break
	for key in ["w","a","d","brake"]: press(key,false,mobile)
	print("Result ",s.elapsed," ",r.reason," ",chain.note," ",r.coach.offset," predictions ",w.forecast_count-before)
	check(warned and w.body==-1 and w.points.is_empty(),"Warn then clear")
	check(w.forecast_count-before<=s.elapsed*12.+3,"Forecast rate limited")
	if correct:
		check(r.coach.clean and chain.state==chain.LESSON,"Corrected bend succeeds")
	else:
		check(r.reason.contains("Dolly "+str(expected)) and absf(s.elapsed-first_hit)<.15,"Predicted impact matches")
	await shot("sweep-result-"+str(correct)+"-"+str(mobile))

func run():
	g=load("res://play.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	f=g.freight
	r=f.relay
	chain=r.chain
	chain.bank=530
	chain.best=420
	var saved=r.coach
	var render=DisplayServer.get_name()!="headless"
	for touch in [false,true] if render else [false]:
		mobile=touch
		if mobile:
			root.size=Vector2i(390,844)
			g.hud.touch_input=true
		await shot("sweep-grid")
		tap("crew")
		await shot("sweep-contract")
		choose(2)
		await shot("sweep-pick-"+str(mobile))
		lesson()
		check(chain.learning and chain.state==chain.DRIVE,"Half-speed option")
		await attempt(false)
		g.command("action")
		g.command("bridge")
		check(chain.state==chain.LESSON and chain.pot==0,"No offer on practice loss")
		tap("recover")
		check(chain.learning and r.waiting,"Repeat from bend")
		await attempt(true)
		g.command("action")
		check(chain.pot==0 and chain.bank==530 and chain.best==420 and chain.earned==[0,0,0],"Practice has no payout")
		lesson()
		check(not chain.learning and r.waiting and chain.diversion.route==2,"Return to real attempt")
		await attempt(false,128)
		check(chain.state==chain.LOST,"Scored failure")
		tap("recover")
		await shot("sweep-retry")
		choose(1)
		check(chain.sweep.body==-1 and not chain.learning,"Wide unaffected")
		await shot("sweep-wide")
		tap("board")
		check(r.coach==saved and not r.on and chain.state==chain.OFF,"Career restored")
		g.command("rush")
	g.queue_free()
	await process_frame
	print("Sweep errors ",failures)
	quit(1 if failures else 0)
