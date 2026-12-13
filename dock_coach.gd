extends RefCounted

# Brake with the steering released. Keep the live load and hitch poses untouched.
var ghost
var offset=Vector2.ZERO
var blocked=false
var square=false
var clean=false
var streak=0
var best=INF
var feedback=""

func project(f,s,dt):
	if not ghost: ghost=f.FreightShift.new()
	ghost.tug=s.tug
	ghost.heading=s.heading
	ghost.carts=s.carts.duplicate()
	ghost.angles=s.angles.duplicate()
	ghost.places=s.places.duplicate()
	ghost.KG=s.KG.duplicate()
	ghost.weather=s.weather
	ghost.loader=s.loader
	ghost.speed=s.speed
	ghost.steering=s.steering
	ghost.contact=false
	var tick=maxf(dt,1./240.)/maxi(1,ceili(dt*60.))
	# Heavy wet braking from boost takes under 1.5 s.
	for i in ceili(1.6/tick):
		if ghost.speed==0.: break
		ghost.drive(tick,0.,0.,true)
	blocked=ghost.contact
	offset=miss(ghost)
	square=aligned(ghost)

func miss(s):
	return s.carts[0]-Vector2(32.,18.5)

func aligned(s):
	return absf(s.angles[0])<=.14 and absf(s.heading)<=.19

func in_box():
	return not blocked and square and absf(offset.x)<=.66 and absf(offset.y)<=.59

func description():
	if blocked: return "Brake path obstructed"
	var side="centered" if absf(offset.y)<.005 else "%.2f m %s"%[absf(offset.y),"left" if offset.y<0 else "right"]
	return "Brake point    /    "+side+("    /    angled" if not square else "")

func start(s):
	s.straighten(12.)
	s.tug.y=15.4
	for i in 4: s.carts[i].y=s.tug.y
	s.started=false
	clean=false
	feedback=""

func grade(s,r):
	offset=miss(s)
	clean=false
	if r.reason!="": feedback=r.reason
	elif r.cleared.min()!=1: feedback="Keep rolling until the last dolly clears."
	elif r.bruised: feedback="Ease off boost before the turn."
	elif absf(offset.y)>.59: feedback="Steer a little earlier to the "+("right." if offset.y<0 else "left.")
	elif absf(offset.x)>.66: feedback="Brake later." if offset.x<0 else "Brake earlier."
	elif not aligned(s): feedback="Straighten before the amber box."
	else:
		clean=true
		best=minf(best,offset.length())
		feedback="Centered within 18 cm." if offset.length()<.18 else "Aim inside 18 cm for a precision stop."
	streak=streak+1 if clean else 0

func results(h,s,r):
	var x=h.size.x*.5
	var y=h.size.y*.5-188
	h.box(Rect2(x-308,y,616,376),h.NAVY,18)
	var tint=h.MINT if clean else h.AMBER
	var title="PRECISION STOP" if clean and offset.length()<.18 else "CLEAN STOP" if clean else "TRY AGAIN"
	h.words(Vector2(x-278,y+53),title,30,tint,true)
	h.words(Vector2(x+114,y+51),"STREAK    %d"%streak,18,h.WHITE,true)
	var along="%.2f m %s"%[absf(offset.x),"short" if offset.x<0 else "long"]
	var lateral="%.2f m %s"%[absf(offset.y),"left" if offset.y<0 else "right"]
	h.words(Vector2(x-278,y+99),along+"    /    "+lateral+"    /    %.1f° yaw"%absf(rad_to_deg(s.angles[0])),20,h.WHITE,true)
	h.words(Vector2(x-278,y+139),feedback,21,tint,true)
	var record="Closest clean stop    %.2f m"%best if is_finite(best) else "Clear all five without a load shift."
	h.words(Vector2(x-278,y+181),record,18,h.FAINT)
	h.button("recover",Rect2(x-278,y+211,266,70),"R    Try bend",h.MINT,h.NAVY,22)
	h.button("bridge",Rect2(x+12,y+211,266,70),"B    Full relay")
	h.button("rush",Rect2(x-278,y+294,266,57),"Z    Ramp Rush")
	h.button("board",Rect2(x+12,y+294,266,57),"F    Career")
