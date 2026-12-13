extends RefCounted
# The white marker estimates where the tug would stop under full braking.
static func stopping_point(s):
	var decel=7.2/(1.+.25*s.train_mass()/7200.)
	if s.wet(): decel*=.76
	return s.tug.x+cos(s.heading)*signf(s.speed)*s.speed*s.speed/(2.*decel)

static func panel(hud):
	var x=hud.size.x*.5
	var y=116 if hud.root.crew.mode==0 else 184
	if hud.tall:
		y=299
		# Leave twelve logical pixels before the driver's shoulder button.
		if hud.root.view==1: x=minf(x,hud.size.x-208.-12.-206.)
	return Rect2(x-206,y,412,90)

static func draw(hud,s,task):
	if not s.started: return
	var bounds=panel(hud)
	var x=bounds.get_center().x
	var y=bounds.position.y
	var target=task[2]
	var gap=target-s.tug.x
	var predicted=stopping_point(s)-target
	var aligned=absf(gap)<.13 and absf(s.tug.y-s.LANE)<.13 and absf(s.heading)<.05
	var aim=hud.root.aim
	var tracked=aim.visible and task.size()>3 and aim.key[0]==s and aim.cart==task[3]
	if tracked:
		gap=aim.goal.x-s.carts[aim.cart].x
		predicted=aim.predicted.x-aim.goal.x
		aligned=aim.in_range
	var color=hud.MINT if aligned else hud.AMBER
	if tracked and aim.obstruction: color=Color("ff705d")
	hud.box(bounds,hud.NAVY)
	hud.words(Vector2(x-188,y+25),aim.caption() if tracked else "BRAKE POINT",15,color if tracked else hud.FAINT,true)
	hud.words(Vector2(x+62,y+25),"%+.2f m"%predicted,17,color,true)
	var center=y+57
	var scale=clampf(160./maxf(.2,absf(gap)),8.,108.)
	hud.box(Rect2(x-184,center-14,368,28),Color("213447"),4)
	var tolerance=maxf(3,.13*scale)
	hud.box(Rect2(x-tolerance,center-14,2*tolerance,28),Color("246c5e"),2)
	for i in [-1,1]:
		for j in 5:
			var u=x+i*(j+1)*33
			hud.draw_line(Vector2(u,center-3),Vector2(u,center+3),hud.FAINT,1.5)
	hud.draw_line(Vector2(x,center-20),Vector2(x,center+20),hud.MINT,3.)
	var stop=x+clampf(predicted*scale,-183.,183.)
	var current=x+clampf(-gap*scale,-183.,183.)
	hud.draw_line(Vector2(current,center),Vector2(stop,center),color,4.)
	hud.draw_circle(Vector2(current,center),7.,color)
	hud.draw_line(Vector2(stop,center-11),Vector2(stop,center+11),hud.WHITE,4.)
