extends "res://tests/bend_coach.gd"

var chain
var mobile=false
func tap(k):
	if mobile:
		check(g.hud.buttons.has(k),"Visible "+k)
		input(k,true,true)
		input(k,false,true)
	else:
		var code={"crew":KEY_G,"bridge":KEY_B,"action":KEY_E,"recover":KEY_R,"board":KEY_F}[k]
		input(code,true)
		input(code,false)
	g._process(1./30.)

func bend(bad=false):
	var s=g.s
	var old=[]
	var seen=false
	g._process(.05)
	for i in 115:
		var d=atan2(r.lookahead(s),3.5)-s.heading
		var brake=s.tug.x>24 and r.coach.offset.x>-.28
		var keys=["brake"] if brake else ["w"]
		if not bad and not brake and absf(d)>.07: keys.append("d" if d>0 else "a")
		for k in old:
			if not keys.has(k): press(k,false,mobile)
		for k in keys:
			if not old.has(k): press(k,true,mobile)
		old=keys
		for tick in 3: g._process(1./30.)
		if s.tug.x>28 and not seen:
			seen=true
			await shot("chain-turn-"+str(chain.index)+"-"+str(mobile))
		if r.stopped(): break
	for k in old: press(k,false,mobile)
	print(f.NAMES[chain.index]," state ",chain.state," offset ",r.coach.offset," stress ",r.peak_stress," pot ",chain.pot," ",chain.note)

func run():
	g=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	f=g.freight
	r=f.relay
	chain=r.chain
	r.best[0]=24.
	f.best[0]=12.
	r.coach.streak=5
	f.job=2
	var saved=r.coach
	var render=DisplayServer.get_name()!="headless"
	for touch in [false,true] if render else [false]:
		mobile=touch
		if mobile:
			root.size=Vector2i(390,844)
			g.hud.touch_input=true
		await shot("chain-grid-"+str(mobile))
		var start=chain.bank
		tap("crew")
		check(chain.state==chain.DRIVE and r.practice and r.coach!=saved and f.job==0,"Start from grid")
		if failures: break
		await shot("chain-start-"+str(mobile))
		await bend()
		check(chain.state==chain.OFFER and chain.pot>=300,"Earn first offer")
		if failures: break
		await shot("chain-offer-"+str(mobile))
		var first=chain.pot
		tap("action")
		g.command("action")
		check(chain.state==chain.BANKED and chain.bank==start+first,"Bank once")
		await shot("chain-bank-"+str(mobile))
		tap("recover")
		await shot("chain-retry")
		await bend()
		await shot("chain-repeat")
		tap("bridge")
		check(f.job==1 and g.s.weather=="Night" and chain.pot==first,"Risk carried to glass")
		var current=g.s
		for k in ["bridge","recover","reset","action"]: g.command(k)
		check(g.s==current and chain.state==chain.DRIVE,"Cannot reroll a live risk")
		await shot("chain-glass-"+str(mobile))
		await bend(true)
		check(chain.state==chain.LOST and chain.loss==first and chain.bank==start+first and chain.pot==0,"Second loss preserves cash")
		await shot("chain-lost-"+str(mobile))
		tap("recover")
		for j in 3:
			await shot("chain-live-"+str(j)+"-"+str(mobile))
			await bend()
			await shot("chain-pass-"+str(j)+"-"+str(mobile))
			if j<2:
				check(chain.state==chain.OFFER,"Next offer")
				if failures: break
				tap("bridge")
		check(chain.state==chain.BANKED and chain.pot>=2000 and chain.bank==start+first+chain.pot,"Full chain auto bank")
		if failures: break
		tap("board")
		check(not r.on and not r.practice and chain.state==chain.OFF and r.coach==saved and saved.streak==5 and f.job==2,"Prior mode and contract restored")
		check(r.best[0]==24. and f.best[0]==12. and g.career.records.is_empty(),"Records unchanged")
		g.command("rush")
	if failures==0:
		g.command("crew")
		g._process(.1)
		g.hud.holds[1]="w"
		g._process(.12)
		g.hud.holds.clear()
		g.command("menu")
		var timer=g.s.elapsed
		g._process(.15)
		check(g.s.elapsed==timer and g.hud.interrupted,"Contract pause")
		g.command("continue_shift")
		for tick in 103: g._process(.1)
		check(chain.state==chain.LOST and chain.note.contains("late") and not g.s.contact,"Deadline ends idle attempt")
		g.command("recover")
		mobile=false
		await bend()
		g.command("bridge")
		g._process(.05)
		# Straight-line boost and emergency braking trigger cargo stress.
		var braking=false
		for tick in 250:
			braking=braking or g.s.speed>=7.1
			r.advance(g,f,1./60.,0. if braking else 1.,0.,braking,true)
			if r.stopped(): break
		print("Glass stress ",r.peak_stress," ",chain.note)
		check(chain.state==chain.LOST and chain.note.contains("cracked"),"Overstress aborts before dock")
		g.command("recover")
		await bend()
		g.command("bridge")
		await bend()
		g.command("bridge")
		g._process(.05)
		# Force a clean practice stop that misses the stricter wet contract.
		g.s.straighten(35.49)
		g.s.tug.y=18.5
		for i in 4: g.s.carts[i].y=18.5
		r.waiting=false
		r.advance(g,f,.01,0.,0.,false,false)
		check(chain.state==chain.LOST and chain.note.contains("Heavy") and r.coach.clean,"51 cm would pass ordinary dock but loses wet load")
		g.command("board")
	g.queue_free()
	await process_frame
	print("Contract errors ",failures)
	quit(1 if failures else 0)
