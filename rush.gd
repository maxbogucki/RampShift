extends "res://course.gd"
# A timed run borrows the school scene. No career scores or checkpoints.
const ROUTES=["Daybreak","Night freight","Storm front"]
const SKY=["Dawn","Night","Rain"]
const GOLD=[14.,15.,16.]
var active=false
var route=0
var won=false
var fuel=0.
var split=""
var flash=0.
var best=[0.,0.,0.]
var splits=[]
var previous=[[],[],[]]
var record=false
var original
var board_before=false
var selected_before=0

func open(g):
	board_before=g.hud.board
	selected_before=g.school.selected
	g.hud.board=false
	g.school.open(g)
	original=g.school.course
	g.school.course=self
	g.school.selected=4
	active=true
	retry(g)

func retry(g):
	g.school.start(g)
	g.s.started=false
	g.walk.wait_controls=false
	g.hud.buttons.clear()
	g.update_camera(0.)

func start(s):
	super.start(s)
	won=false
	record=false
	splits=[]
	fuel=2.4
	flash=0.
	s.weather=SKY[route]
	var lane=[16.,18.,20.][route]
	width=[4.1,3.65,3.5][route]
	gates=[Vector2(-11,12),Vector2(7,lane),Vector2(17,lane)]
	finish=Vector2(36,[16.,15.,14.][route])

func path(x):
	return 12.+(gates[1].y-12.)*smoothstep(-10.,8.,x)+(finish.y-gates[1].y)*smoothstep(18.,35.,x)

func build(w):
	super.build(w)
	for i in 3:
		var gate=gates[i]
		for sign_x in [-1,1]:
			var base=Vector3(gate.x,.85,gate.y+width*sign_x)
			w.shape(scene,base+Vector3.UP*.67,Vector3(.081,1.3,.081),"fe9437+")
			w.bar(scene,base+Vector3.UP*1.26,base+Vector3(0,1.26,-sign_x*.54),.085,"fe9437+")
	for j in range(-17,34,4):
		var p=Vector3(j,.043,path(j))
		var heading=Vector3(1.,0.,path(j+1)-p.z).normalized()
		for side in [-1,1]:
			w.bar(scene,p,p-heading*.6+heading.cross(Vector3.UP)*side*.38,.073,"34e6c4+")
	var goal=Vector3(finish.x,.05,finish.y)
	for side in [-1,1]:
		w.bar(scene,goal,goal+Vector3(side*.77,0,0),.08,"ffbd51+")
		w.bar(scene,goal,goal+Vector3(0,0,side*.77),.08,"ffbd51+")

func done():
	return won or reason!=""

func command(g,k):
	match k:
		"recover","reset": retry(g)
		"camera":
			g.view=1-g.view
			g.orbit=0.
			g.pitch=0.
			g.update_camera(0.)
		"graphics": g.graphics(not g.economy)
		"audio": g.muted=not g.muted
		"board","cancel","menu","rush","operator","training":
			active=false
			g.school.close(g)
			g.school.course=original
			g.school.selected=selected_before
			g.hud.board=board_before
			g.hud.buttons.clear()
			if k=="operator" and not board_before and g.s.operator: g.command("operator")
			if k=="training" and not board_before: g.command("training")
		"action","next","previous","route":
			if k=="action":
				if reason!="": retry(g)
				return
			if g.s.started and not done(): return
			route=posmod(route+(-1 if k=="previous" else 1),3)
			if scene:
				scene.queue_free()
				scene=null
				markers.clear()
			retry(g)

func advance(g,dt,gas,turn,brake,boost):
	if done(): return
	var s=g.s
	if not s.started and gas<=0.: return
	var full=boost and gas>.2 and fuel>0 and not brake
	if full and s.speed>=4.45: fuel=maxf(0.,fuel-dt)
	# Shorter steering travel and self-centering make keyboard taps useful.
	var steer=turn*.44
	if absf(turn)<.02 and gas>0.: steer=clampf(s.heading*1.9,-.49,.49)
	var before=cleared.min()
	s.update(dt,gas*(1.6 if full else 1.),steer,brake)
	check_train(s)
	flash=maxf(0.,flash-dt)
	if reason!="": return
	if cleared.min()>before and cleared.min()>splits.size():
		fuel=minf(3.,fuel+.85)
		split="GATE %d   /   +0.85 BOOST"%cleared.min()
		if best[route]>0:
			split="GATE %d     %+.2f s vs best"%[cleared.min(),s.elapsed-previous[route][before]]
		splits.append(s.elapsed)
		flash=1.25
		if not g.muted: g.sound.channels.click.play()
	if parked(s):
		won=true
		record=best[route]==0. or s.elapsed<best[route]
		if record:
			best[route]=s.elapsed
			previous[route]=splits.duplicate()
		if not g.muted: g.sound.channels.clear.play()

func draw(h,s):
	var w=h.size.x
	var cx=w*.5
	var bottom=h.size.y
	var pb="--.--" if best[route]==0 else "%.2f"%best[route]
	var y=bottom-(389 if h.tall else 137)
	h.box(Rect2(24,22,328,92),h.NAVY)
	h.words(Vector2(45,55),"RAMP RUSH     /     0%d"%[route+1],17,h.AMBER,true)
	h.words(Vector2(44,93),ROUTES[route],28,h.WHITE,true)
	h.box(Rect2(w-352,22,328,92),h.NAVY)
	h.words(Vector2(w-330,60),"%05.2f s"%s.elapsed,31,h.MINT,true)
	h.words(Vector2(w-330,93),"GOLD  %.0f s       BEST  %s"%[GOLD[route],pb],17,h.WHITE,true)
	if done():
		var top=bottom*.5-157
		h.box(Rect2(cx-335,top,670,314),h.NAVY,18)
		var medal="GOLD" if s.elapsed<=GOLD[route] else "SILVER" if s.elapsed<=GOLD[route]+4 else "BRONZE"
		h.words(Vector2(cx-300,top+47),("NEW BEST    /    " if record else "")+medal if won else "RUN ENDED    /    %d OF 3 GATES"%cleared.min(),21,h.AMBER,true)
		h.words(Vector2(cx-300,top+103),"%.2f seconds"%s.elapsed if won else reason,34,h.WHITE,true)
		h.words(Vector2(cx-300,top+148),"All four dollies clear. Tug parked." if won else "Steer early. The rear dollies cut inside your turn.",21,h.FAINT)
		h.button("recover",Rect2(cx-302,top+181,290,72),"R    Retry",h.MINT,h.NAVY,23)
		h.button("route",Rect2(cx+12,top+181,290,72),"Next course",Color("29475b"))
		h.button("board",Rect2(cx-302,top+258,290,51),"F    Career")
		h.button("freight",Rect2(cx+12,top+258,290,51),"X    Cargo Sprint",h.AMBER,h.NAVY)
		return
	h.button("board",Rect2(24,128,204,62),"F    Career")
	h.button("camera",Rect2(w-228,272 if not s.started else 128,204,62),"C    Cab" if h.root.view==0 else "C    Chase")
	if not s.started:
		h.button("bridge",Rect2(w-252,128,228,62),"B    Ramp Relay",h.MINT,h.NAVY,21)
		h.button("freight",Rect2(w-252,200,228,62),"X    Cargo Sprint",h.AMBER,h.NAVY,21)
		h.button("route",Rect2(24,200,204,62),"Next course")
		h.button("crew",Rect2(cx-152,437 if h.tall else 110,304,64),"G    Contracts",h.MINT,h.NAVY,22)
		h.button("lift",Rect2(24,272,204,62),"L    Dock practice",Color("25445c"),h.MINT,19)
	else:
		h.button("recover",Rect2(24,200,204,62),"R    Retry")
	var banner_y=350 if h.tall else 22
	h.box(Rect2(cx-198,banner_y,396,74),h.NAVY)
	for i in 3:
		h.box(Rect2(cx-176+i*121,banner_y+16,109,10),h.MINT if cleared.min()>i else h.AMBER if cleared[0]>i else Color("42586b"),4)
	h.draw_string(h.bold,Vector2(cx-186,banner_y+57),split if flash>0. else "FULL TRAIN     /     %d OF 3 GATES"%cleared.min(),HORIZONTAL_ALIGNMENT_CENTER,372,19,h.MINT if flash>0 else h.WHITE)
	var gap=finish.x-s.tug.x
	var cue="W + A / D    Drive through the gates" if not h.touch_ui() else "Use arrows to steer through the gates"
	var sub="Park inside the box. Beat the gold time."
	if s.started:
		cue="Follow the green line"
		sub="Keep all four dollies inside the posts"
		var delta=atan2(path(s.tug.x+4.5)-s.tug.y,4.5)-s.heading
		if absf(delta)>.075: cue="Steer right" if delta>0. else "Steer left"
		if cleared[0]==3:
			var remain=finish.x-preload("res://lane.gd").stopping_point(s)
			sub="Stop box   %+.1f m      Side   %+.1f m"%[gap,finish.y-s.tug.y]
			if gap< -1.25: cue="Reverse into the box"
			elif remain<1.1 and absf(s.speed)>.1: cue="BRAKE NOW"
			elif absf(gap)<1.25 and absf(s.heading)>=.18: cue="Straighten the tug"
			elif absf(gap)<1.25: cue="Center the tug"
	h.box(Rect2(cx-228,y,456,112),h.NAVY)
	h.draw_string(h.bold,Vector2(cx-216,y+39),cue,HORIZONTAL_ALIGNMENT_CENTER,432,21,h.AMBER if cue=="BRAKE NOW" else h.MINT)
	h.draw_string(h.font,Vector2(cx-218,y+71),sub,HORIZONTAL_ALIGNMENT_CENTER,436,18,h.WHITE)
	h.box(Rect2(cx-203,y+87,406,8),Color("334858"),3)
	h.box(Rect2(cx-203,y+87,406*fuel/3.,8),h.AMBER,3)
	if s.started:
		h.box(Rect2(w-228,203,204,62),h.NAVY)
		h.words(Vector2(w-203,243),"%04.1f km/h"%(absf(s.speed)*3.6),23,h.AMBER if absf(s.speed)>4.55 else h.WHITE,true)
		if cleared[0]==3:
			var center=Vector2(cx,y-40)
			h.box(Rect2(center.x-228,center.y-26,456,52),h.NAVY)
			h.box(Rect2(center.x-46,center.y-12,92,24),Color("206055"),4)
			h.draw_line(center-Vector2(205,0),center+Vector2(205,0),h.FAINT,2)
			var stop=preload("res://lane.gd").stopping_point(s)-finish.x
			var marker=center+Vector2(clampf(stop*36.8,-204.,204.),0)
			h.draw_circle(marker,9,h.MINT if absf(stop)<1.25 else h.AMBER)
	h.arrows()
	h.button("creep",Rect2(w-270,bottom-251,242,108) if h.tall else Rect2(w-206,bottom-199,184,86),"Shift   Boost",Color("5b3a13"),h.AMBER)
	h.button("brake",Rect2(w-270,bottom-133,242,108) if h.tall else Rect2(w-206,bottom-106,184,86),"Space   Brake")
