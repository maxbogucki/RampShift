extends RefCounted

# Store only motion and gate state. A retry always runs in a fresh unscored shift.
var pace=preload("res://pace.gd").new()
var active=false
var anchor={}
var previous=Vector2.ZERO
var rewind={}
var recent=[]
var peak=0.
var at=Vector2.ZERO
var cause=""
var speed=0.
var trace=PackedFloat32Array()

func reset():
	active=false
	anchor={}
	previous=Vector2.ZERO
	begin()

func begin():
	pace.begin()
	rewind={}
	recent.clear()
	peak=0.
	cause=""
	trace.resize(48)
	trace.fill(-1.)

func sample(s,r):
	if not recent.is_empty() and s.elapsed-recent.back().time<.099: return
	recent.append({"time":s.elapsed,"pos":s.tug,"yaw":s.heading,"speed":s.speed,
		"turn":s.steering,"carts":s.carts.duplicate(),"angles":s.angles.duplicate(),
		"gates":r.cleared.duplicate(),"stress":r.stress})
	if recent.size()>21: recent.pop_front()

func measure(s,r,braking,velocity):
	var bin=clampi(floori((s.tug.x-12.)*2.),0,47)
	trace[bin]=maxf(trace[bin],r.stress)
	if r.stress<=peak: return
	peak=r.stress
	at=s.tug
	speed=absf(velocity)*3.6
	cause="Braking" if braking else "Turn"
	rewind=recent.front()

func launch(g,f,section,repeat=false):
	if not repeat:
		anchor=rewind if section else {}
		previous=at if not anchor.is_empty() else Vector2.ZERO
	active=true
	var c=f.relay.chain
	c.optics=true
	c.start(g,f,0)
	if anchor.is_empty(): return
	var s=g.s
	var r=f.relay
	s.tug=anchor.pos
	s.heading=anchor.yaw
	s.steering=anchor.turn
	s.speed=anchor.speed
	s.carts=anchor.carts.duplicate()
	s.angles=anchor.angles.duplicate()
	r.cleared=anchor.gates.duplicate()
	r.stress=anchor.stress
	r.peak_stress=anchor.stress
	if anchor.stress>0.:
		peak=anchor.stress
		at=anchor.pos
		speed=absf(anchor.speed)*3.6
		cause="At restart"
		rewind=anchor
	g.road.update(s,0.)
	g.world.sync(s,0.)
	r.refresh(g.world)
	g.update_camera(0.)

func summary():
	if peak==0.: return "No stress recorded"
	return "%s   /   %d%%   /   %.1f km/h   /   %.1f m %s gate"%[cause,floori(peak*100),speed,absf(at.x-17.),"past" if at.x>=17. else "before"]

func result(h,r):
	var x=h.size.x*.5
	var extra=72 if anchor.is_empty() and pace.enabled else 0
	var y=h.size.y*.5-258-extra*.5
	h.box(Rect2(x-318,y,636,516+extra),h.NAVY,18)
	h.words(Vector2(x-282,y+46),"OPTICS PRACTICE    /    NO POINTS",18,h.MINT,true)
	h.words(Vector2(x-282,y+96),"Clean delivery" if r.coach.clean else "Try again",32,h.WHITE,true)
	h.words(Vector2(x-282,y+136),summary(),19,h.WHITE,true)
	var left=x-276
	for i in 48:
		var height=3.+65.*clampf(trace[i]/.30,0.,1.)
		h.box(Rect2(left+i*11.5,y+222-height,9,height),h.FAINT if trace[i]<0. else h.AMBER if trace[i]>.15 else h.MINT,2)
	if peak>0.:
		var p=left+clampf(at.x-12.,0.,24.)*23.
		h.draw_line(Vector2(p,y+149),Vector2(p,y+225),h.WHITE,2.)
	for i in 3:
		h.words(Vector2(left+[0,98,474][i],y+249),["START","GATE","DOCK"][i],15,h.FAINT,true)
	var tip=r.coach.feedback
	if peak>=.30:
		tip="Coast before braking." if cause=="Braking" else "Release boost before turning."
	h.words(Vector2(left,y+285),tip,20,h.AMBER,true)
	if extra:
		pace.report(h,left,y+321,r.coach.clean)
		y+=extra
	h.button("recover",Rect2(x-282,y+306,276,70),"R    Retry peak" if peak>0 else "R    Retry",h.MINT,h.NAVY)
	h.button("bridge",Rect2(x+6,y+306,276,70),"B    Full practice")
	h.button("lift",Rect2(x-282,y+388,564,58),"L    Scored Optics run")
	h.button("board",Rect2(x-282,y+454,564,48),"F    Career")
