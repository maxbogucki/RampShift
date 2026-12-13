extends "res://tests/relay.gd"

func input(k,pressed,touch=false):
	if touch:
		var event=InputEventScreenTouch.new()
		event.index=1
		event.pressed=pressed
		event.position=g.hud.buttons.get(k,Rect2()).get_center()
		g.hud._input(event)
	else:
		var event=InputEventKey.new()
		event.keycode=k
		event.physical_keycode=k
		event.pressed=pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func run():
	g=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	f=g.freight
	r=f.relay
	g.command("bridge")
	cargo()
	var s=g.s
	var base=f.penalty
	var render=DisplayServer.get_name()!="headless"
	for touch in [false,true] if render else [false]:
		if touch: root.size=Vector2i(390,844)
		g.command("recover")
		g._process(.05)
		g.command("action")
		check(f.penalty==base and s.tug.x==4.,"No shortcut before gate")
		# Steer a metre to the left of the receiving line at five decisions/sec.
		for i in 65:
			var delta=atan2(r.lookahead(s)-(1.12 if s.tug.x>17. else 0.),3.5)-s.heading
			var gap=36.-preload("res://lane.gd").stopping_point(s)
			print("Input ",i*.2," ",s.tug," ",s.heading," ",delta," ",gap)
			for pair in [[KEY_W,gap>.55],[KEY_SPACE,gap<=.55],[KEY_D,delta>.07],[KEY_A,delta<-.07]]:
				input(pair[0],pair[1])
			for tick in 6: g._process(1./30.)
			if r.stopped() or (s.speed==0 and s.tug.x>33.): break
		for k in [KEY_W,KEY_A,KEY_D,KEY_SPACE]: input(k,false)
		print("Miss ",s.tug," dolly ",s.carts[0]," cleared ",r.cleared," ",r.reason)
		check(r.cleared.min()==1 and r.leg==r.TRUCK and r.reason=="" and s.speed==0 and absf(s.carts[0].y-18.5)>.59,"Parked off line after a clean crossing")
		if touch: g.hud.touch_input=true
		await shot("side-"+str(touch))
		var before=s.elapsed
		var hits=f.penalty
		var trigger="action" if touch else KEY_E
		input(trigger,true,touch)
		input(trigger,false,touch)
		g.command("action")
		check(s.elapsed==before and f.penalty==hits+2. and s.tug.y==18.5 and r.cleared.min()==1 and s.locks[0],"Realign once with gate credit and elapsed intact")
		if failures: break
		g._process(.05)
		await shot("lined-"+str(touch))
		var forward="w" if touch else KEY_W
		var brake="brake" if touch else KEY_SPACE
		input(forward,true,touch)
		for i in 20:
			for tick in 3: g._process(1./30.)
			if preload("res://lane.gd").stopping_point(s)>35.6: break
		input(forward,false,touch)
		input(brake,true,touch)
		for tick in 60: g._process(1./30.)
		input(brake,false,touch)
		print("Touch ",touch," time to feed ",s.elapsed-before)
		check(r.leg==r.FEED and s.places[0]=="cart","Brake into deck 08")
		for i in 500:
			var gap=f.forecast(s)
			r.advance(g,f,1./60.,-signf(gap),0.,absf(gap)<.06,false)
			if r.stopped(): break
		check(r.leg==r.SIGNED and r.clean_best[f.job]==0. and r.best[f.job]==0. and not r.pb,"Assisted finish separate from records")
		await shot("assisted-"+str(touch))
	g.command("recover")
	check(s.elapsed==r.stamp and f.penalty==base and r.cleared.max()==0,"Drive retry clears recovery cost and gate")
	g.command("board")
	g.queue_free()
	await process_frame
	print("Realign errors ",failures)
	quit(1 if failures else 0)
