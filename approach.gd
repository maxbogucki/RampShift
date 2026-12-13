extends RefCounted
# Low-speed training envelope. The rear bogie tracks a painted 10 m arc.
# Heading zero points toward the fuselage along -Z. Positive yaw turns left.
const START=1.13
const RADIUS=10.
const ARC_END=12.4
const WHEELBASE=5.32
const REAR=9.215
const CENTER=6.555
const STOP=10.70
const FRONT=2.51
const WIDTH=1.87
const LENGTH=4.045
var active=false
var rear=Vector2.ZERO
var yaw=0.
var speed=0.
var wheel=0.
var failed=""
var markers
var rolled=0.

func arc(angle):
	return Vector2(RADIUS*(cos(angle)-1.),ARC_END+RADIUS*sin(angle))

func center():
	return rear+Vector2.UP.rotated(-yaw)*(REAR-CENTER)

func front():
	return rear+Vector2.UP.rotated(-yaw)*(REAR-FRONT)

func place(s):
	s.loader=center()-Vector2(0,CENTER)
	s.loader_yaw=yaw
	s.loader_turn=wheel
	s.loader_distance=rolled
	s.jogging=absf(speed)>.02

func start(s):
	active=true
	s.loader_driving=true
	failed=""
	speed=0.
	wheel=1.
	rolled=0.
	yaw=-START
	rear=arc(START)
	s.lift=s.LOW
	s.bridge=3.55
	s.straighten(-20.)
	s.weather="Dawn"
	place(s)

func hit(s):
	var p=center()
	var axis=Vector2.UP.rotated(-yaw)
	# Main frame and the raised operator's station have different widths.
	var cab=p+axis*1.9-axis.orthogonal()*2.18
	for box in s.BLOCKS:
		# The last static tug blocker is the loader's own control platform.
		if box==s.BLOCKS[-1]: continue
		if s.overlaps(p,axis,Vector2(LENGTH,WIDTH),box) or s.overlaps(cab,axis,Vector2(1.25,.45),box): return "Equipment contact"
	var span=axis.abs()*LENGTH+axis.orthogonal().abs()*WIDTH
	var station=axis.abs()*1.25+axis.orthogonal().abs()*.45
	var low=(p-span).min(cab-station)
	var high=(p+span).max(cab+station)
	if low.y<2.75: return "Too close to aircraft"
	if low.x< -15.5 or high.x>6. or high.y>25.: return "Left approach zone"
	return ""

func tick(s,dt,gas,turn,brake):
	if failed!="": return
	wheel=move_toward(wheel,turn,dt*4.8)
	speed=move_toward(speed,0. if brake else gas*1.72,dt*(3.45 if brake else 1.45))
	var before=rear
	var old=yaw
	var travel=speed*dt
	var change=travel*wheel/RADIUS
	rear+=Vector2.UP.rotated(-yaw-change*.5)*travel
	yaw+=change
	failed=hit(s)
	if failed!="":
		rear=before
		yaw=old
		speed=0.
		s.collisions+=1
		s.contact=true
	else: rolled+=travel
	s.elapsed+=dt
	place(s)

func ready():
	return failed=="" and speed==0. and absf(yaw)<.077 and absf(front().x)<.46 and absf(rear.y-STOP)<.56

func hide():
	active=false
	if markers: markers.visible=false

func show(w):
	if markers:
		markers.visible=true
		return
	markers=w.group(w)
	for i in 15:
		var a=START*i/15.
		var b=a+START*.64/15.
		var p=arc(a)
		var q=arc(b)
		w.bar(markers,Vector3(p.x,.029,p.y),Vector3(q.x,.029,q.y),.046,w.TEAL)
	for j in [-1,1]:
		w.shape(markers,Vector3(j*2.09,.023,STOP-2.66),Vector3(.092,.012,8.28),w.TEAL)
		w.shape(markers,Vector3(j*1.89,.023,STOP),Vector3(.83,.012,.16),w.AMBER)
	w.shape(markers,Vector3(0,.023,STOP-6.74),Vector3(4.18,.012,.093),w.TEAL)
	w.batch_rigid(markers)

func cue():
	if failed!="": return "Retry approach"
	if yaw<-.054: return "Drive forward and hold left"
	if yaw>.077: return "Ease right to straighten"
	if absf(front().x)>.46: return "Correct toward the center"
	if rear.y<STOP-.56: return "Reverse to the box"
	if rear.y-STOP<.54+speed*speed/6.9: return "Brake to park"
	return "Wheels straight   /   Creep forward"

func draw(h):
	var s=h.root.s
	var job=s.incoming!=null
	var left=int(s.LIMIT)-s.report_seconds()
	var timer="%s%02d:%02d"%["+" if left<0 else "",absi(left)/60,absi(left)%60]
	var w=h.size.x
	var y=h.size.y-(370 if h.tall else 144)
	var cx=w*.5
	h.box(Rect2(22,20,314,88),h.NAVY)
	h.words(Vector2(43,53),"EX 007    /    "+timer if job else "RAMP SCHOOL    /    06",17,h.MINT,true)
	h.words(Vector2(43,89),"Loader approach",23,h.WHITE,true)
	h.box(Rect2(w-327,20,305,88),h.NAVY)
	h.words(Vector2(w-305,54),"YAW   %+.1f°"%rad_to_deg(yaw),19,h.MINT if absf(yaw)<.077 else h.AMBER,true)
	h.words(Vector2(w-305,86),"FRONT   %+.2f m"%front().x,18,h.WHITE)
	h.button("guide" if job else "lessons",Rect2(22,121,188,64),"Guide" if job else "All drills")
	if not job or (s.incoming.settling==0. and not s.incoming.at_start()):
		h.button("recover" if job else "reset",Rect2(22,195,188,64),"Reset   -50" if job and failed=="" else "Retry")
	if job and s.incoming.settling==0.:
		h.button("precision",Rect2(22,269,188,64),"Dock   /   "+("Manual" if s.precision else "Assist"))
	h.button("camera",Rect2(w-210,121,188,64),"Cab" if h.root.view==0 else "Chase")
	h.button("board" if job else "menu",Rect2(w-210,195,188,64),"Flight board" if job else "Back to shift")
	h.box(Rect2(cx-224,y,448,113),h.NAVY)
	var velocity="Stopped" if speed==0. else "Creeping" if absf(speed)*3.6<.05 else "%+.1f km/h"%(speed*3.6)
	var info="LINE   %+.1f m      /      %s"%[rear.y-STOP,velocity]
	h.words(Vector2(cx-198,y+38),failed if failed!="" else info,20,h.WHITE,true)
	if job:
		h.box(Rect2(cx-224,y-54,448,47),h.NAVY)
		h.words(Vector2(cx-198,y-24),("In position" if ready() else cue()) if failed=="" else "Contact   /   -30 points",20,h.MINT if failed=="" else h.AMBER,true)
		h.button("action",Rect2(cx-212,y+47,424,56),s.incoming.label(s),h.MINT,h.NAVY,20)
	elif failed!="": h.button("action",Rect2(cx-212,y+47,424,56),cue(),h.AMBER,h.NAVY,20)
	else: h.words(Vector2(cx-198,y+82),cue(),21,h.MINT,true)
	h.arrows()
	var height=h.size.y
	h.button("brake",Rect2(w-270,height-133,242,108) if h.tall else Rect2(w-206,height-106,184,86),"Space   Brake")
	h.button("creep",Rect2(w-270,height-251,242,108) if h.tall else Rect2(w-206,height-199,184,86),"Shift   Creep")
