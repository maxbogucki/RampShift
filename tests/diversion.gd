extends "res://tests/contracts.gd"

func choose(i):
	var key="bay"+str(i+1) if mobile else [KEY_1,KEY_2,KEY_3][i]
	input(key,true,mobile)
	input(key,false,mobile)
	g._process(.05)
	check(chain.diversion.route==i,"Route selected "+str(i))

func lane(bad=false):
	var s=g.s
	var old=[]
	var seen=false
	g._process(.05)
	for i in 180:
		var d=atan2(r.lookahead(s),3.5)-s.heading
		var brake=s.tug.x>24 and r.coach.offset.x>-.28
		var keys=["brake"] if brake else ["w"]
		if not bad and not brake and absf(d)>.07: keys.append("d" if d>0 else "a")
		for k in old:
			if not keys.has(k): press(k,false,mobile)
		for k in keys:
			if not old.has(k): press(k,true,mobile)
		if keys!=old: print(i," ",keys," ",s.tug)
		old=keys
		for tick in 3: g._process(1./30.)
		if i==6:
			g.command("bay1")
			check(g.s==s and chain.diversion.route!=0,"Route locked on throttle")
		if s.tug.x>-.5 and not seen:
			seen=true
			await shot("fork-"+str(chain.diversion.route)+"-"+str(mobile))
		if r.stopped(): break
	for k in old: press(k,false,mobile)
	print("Leg ",chain.index," ",s.elapsed," ",chain.note," ",s.tug," ",r.coach.offset," ",s.carts," ",chain.diversion.cleared," ",r.cleared)

func run():
	g=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	f=g.freight
	r=f.relay
	chain=r.chain
	var render=DisplayServer.get_name()!="headless"
	for touch in [false,true] if render else [false]:
		mobile=touch
		if touch:
			root.size=Vector2i(390,844)
			g.hud.touch_input=true
		await shot("fork-grid")
		tap("crew")
		await shot("fork-menu-"+str(mobile))
		for route in [2,1]:
			await shot("fork-before")
			choose(route)
			await shot("fork-start-"+str(route)+"-"+str(mobile))
			if route==2:
				await lane(true)
				check(chain.state==chain.LOST and chain.pot==0,"Wrong lane rejected")
				await shot("fork-loss")
				tap("recover")
				check(chain.diversion.route==route and chain.diversion.reason=="" and chain.diversion.cleared.max()==0,"Retry restores route")
				await shot("fork-again")
			for j in 3:
				if j:
					tap("bridge")
					await shot("fork-offer")
					var held=chain.pot
					choose(route)
					check(held==chain.pot,"Pot retained")
					await shot("fork-ready")
				await lane()
				await shot("fork-done-"+str(route)+"-"+str(mobile))
				check(chain.pot==chain.earned.reduce(func(a,b): return a+b),"Actual payouts match pot")
				check(chain.state in [chain.OFFER,chain.BANKED] and chain.diversion.cleared.min()==1 and r.cleared.min()==1 and chain.earnings>=chain.PAY[j]+150*route,"All five through both gates")
				if chain.state!=chain.OFFER: break
			tap("recover")
			check(chain.diversion.route==0,"Back to default")
		await shot("fork-back")
		tap("board")
		check(g.career.records.is_empty() and chain.state==chain.OFF and not r.on,"Career untouched")
		g.command("rush")
	g.queue_free()
	await process_frame
	print("Diversion errors ",failures)
	quit(1 if failures else 0)
