extends "res://tests/realign.gd"

func press(name,down,touch):
	if not touch:
		input({"lift":KEY_L,"w":KEY_W,"d":KEY_D,"a":KEY_A,"brake":KEY_SPACE,"recover":KEY_R}[name],down)
		return
	var e=InputEventScreenTouch.new()
	e.index=["lift","w","d","a","brake","recover"].find(name)
	e.position=g.hud.buttons.get(name,Rect2()).get_center()
	e.pressed=down
	g.hud._input(e)

func run():
	g=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	f=g.freight
	r=f.relay
	var render=DisplayServer.get_name()!="headless"
	r.best[0]=27.
	f.best[0]=15.
	r.clean_best[0]=28.
	
	for touch in [false,true] if render else [false]:
		if touch:
			root.size=Vector2i(390,844)
			g.hud.touch_input=true
		await shot("coach-menu-"+str(touch))
		if render:
			var center=g.hud.size.x*.5
			var banner=Rect2(center-198,350 if g.hud.tall else 22,396,74)
			check(not banner.intersects(g.hud.buttons.lift),"Practice button clear of banner")
		press("lift",true,touch)
		press("lift",false,touch)
		g._process(.05)
		var s=g.s
		check(r.practice and r.on and s.tug.x==12. and s.locks[0] and s.places[0]=="cart","Bend selector")
		if not r.practice: break
		await shot("coach-start-"+str(touch))
		var was=r.coach.streak
		var predicted=null
		var previous=[]
		var seen=false
		for i in 65:
			var d=atan2(r.lookahead(s),3.5)-s.heading
			var brake=s.tug.x>24 and r.coach.offset.x>-.44
			var keys=["brake"] if brake else ["w"]
			if not brake and absf(d)>.07: keys.append("d" if d>0 else "a")
			if brake and predicted==null: predicted=r.coach.offset
			if keys!=previous: print("At ",i*.2," ",keys," ",s.tug)
			for k in previous:
				if not keys.has(k): press(k,false,touch)
			for k in keys:
				if not previous.has(k): press(k,true,touch)
			previous=keys
			for tick in 6: g._process(1./30.)
			if s.tug.x>30 and not seen:
				seen=true
				await shot("coach-aim-"+str(touch))
			if r.stopped(): break
		for k in previous: press(k,false,touch)
		print("Result ",r.coach.feedback," actual ",r.coach.miss(s)," projected ",predicted)
		check(predicted!=null and predicted.distance_to(r.coach.miss(s))<.001,"Projected and actual braking agree")
		check(r.coach.clean and r.coach.streak==was+1 and r.cleared.min()==1,"Clean stop without indexing")
		await shot("coach-clean-"+str(touch))
		press("recover",true,touch)
		press("recover",false,touch)
		g._process(.05)
		check(r.practice and r.waiting and s.tug.x==12. and s.elapsed==0.,"Repeatable reset")
		for i in 105:
			r.advance(g,f,.1,1.,0.,false,false)
			if r.stopped(): break
		check(r.stopped() and not r.coach.clean and r.coach.streak==0 and not r.can_realign(s),"Straight run fails, no assist")
		await shot("coach-fail-"+str(touch))
		check(r.best[0]==27. and f.best[0]==15. and r.clean_best[0]==28. and r.history[0].is_empty(),"Practice preserves records")
		g.command("bridge")
		check(not r.practice and not r.on and r.requested and f.phase==f.SPOT,"Full relay resets mode")
		g.command("rush")
		check(g.rush.active,"Back to Rush")
	g.command("board")
	check(not g.school.active and not g.freight.active and g.career.records.is_empty(),"Career isolated")
	g.queue_free()
	await process_frame
	print("Coach errors ",failures)
	quit(1 if failures else 0)
