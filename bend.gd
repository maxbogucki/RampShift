extends RefCounted
# Draw the chain in tug-relative coordinates. Rotate the whole diagram
# with the tractor so a straight chain always reads left to right.
static func condition(s):
	var angle=s.heading
	var limit=0.
	var peak=0.
	var worst=0
	for i in 4:
		var bend=absf(rad_to_deg(angle_difference(s.angles[i],angle)))
		var risk=bend/(46. if i==0 else 27.)
		if risk>limit:
			limit=risk
			peak=bend
			worst=i
		angle=s.angles[i]
	return {"level":0 if limit<.48 else 1 if limit<.76 else 2,"angle":peak,"coupling":worst}

static func panel(hud):
	return Rect2(hud.size.x-208.,405. if hud.tall else hud.size.y-387.,186.,177.)

static func draw(hud,s):
	var bounds=panel(hud)
	var x=bounds.position.x
	var y=bounds.position.y
	hud.box(bounds,hud.NAVY)
	var warning=condition(s)
	var peak=warning.angle
	var worst=warning.coupling
	var color=[hud.MINT,hud.AMBER,Color("ff705d")][warning.level]
	hud.words(Vector2(x+15,y+28),"TRAIN",15,hud.FAINT,true)
	hud.words(Vector2(x+110,y+28),"%4.1f°"%peak,17,color,true)
	var points=[Vector2.ZERO]
	var area=Rect2(Vector2.ZERO,Vector2.ZERO)
	for cart in s.carts:
		var p=(cart-s.tug).rotated(-s.heading)
		points.append(p)
		area=area.expand(p)
	area=area.grow(1.93)
	var ratio=minf(158./area.size.x,93./area.size.y)
	var offset=Vector2(x+93.,y+85.)-area.get_center()*ratio
	hud.draw_line(Vector2(x+13,offset.y),Vector2(x+173,offset.y),Color("56778a"),1.)
	for i in 4:
		var a=offset+points[i]*ratio
		var b=offset+points[i+1]*ratio
		hud.draw_line(a,b,color if worst==i else hud.FAINT,2.)
	for i in 5:
		var a=angle_difference(s.heading,s.angles[i-1]) if i else 0.
		hud.draw_set_transform(offset+points[i]*ratio,a,Vector2.ONE)
		var size=Vector2(2.92,2.18) if i else Vector2(3.,1.94)
		var shape=Rect2(-.5*size*ratio,size*ratio)
		hud.draw_rect(shape,Color("2d475b") if i else hud.WHITE)
		if i:
			var loaded=(i<4 and (s.places[i-1]=="cart" or s.places[i+2]=="cart"))
			if loaded: hud.draw_rect(shape.grow(-2.),hud.AMBER if s.places[i-1]=="cart" else hud.MINT)
			hud.draw_rect(shape,color if worst==i-1 else hud.FAINT,false,1.4)
		else:
			hud.draw_rect(Rect2(Vector2(.15,-.74)*ratio,Vector2(.71,1.48)*ratio),hud.NAVY)
	hud.draw_set_transform(Vector2.ZERO)
	var advice="BRAKE" if warning.level==2 else "EASE STRAIGHT" if warning.level==1 else "DOLLY  "+str(worst+1) if peak>.05 else "STRAIGHT"
	hud.draw_string(hud.bold,Vector2(x+8,y+159),advice,HORIZONTAL_ALIGNMENT_CENTER,170,15,color)
