extends RefCounted

# Isolated arcade shift. The powered rollers are reversible, including a
# short run-out beyond the centre mark. Career uses its normal eased motion.
const Relay=preload("res://relay.gd")
var relay=Relay.new()

class FreightShift extends "res://shift.gd":
	func blocked(p:Vector2,extents:Vector2,angle:=0.0) -> bool:
		return super.blocked(p,extents,angle) or overlaps(p,Vector2.from_angle(angle),extents,Relay.DECK)
	func point(i:int,place:String) -> Vector3:
		if place=="dispatch": return Relay.DEST
		return super.point(i,place)
	func pose(i:int) -> Vector4:
		if moving!=i: return super.pose(i)
		var p=point(i,places[i]).lerp(point(i,destination),progress)
		return Vector4(p.x,p.y,p.z,0.)

enum { SPOT, RECEIVE, LOWER, SEND, DONE }
const NAMES=["Express","Glassware","Heavy haul"]
const SKY=["Dawn","Night","Rain"]
const MASS=[1620,1250,2980]
const HEIGHT=[3.45,3.82,3.22]
const START=[.65,7.8,-1.2]
const GOLD=[13.,15.,17.]
const STEPS=["Spot & raise","Receive","Lower","Deliver"]
var active=false
var board_before=false
var job=0
var phase=SPOT
var best=[0.,0.,0.]
var records=[[],[],[]]
var splits=[]
var comparison=""
var parked=false
var level=false
var velocity=0.
var travel=0.
var distance=0.
var penalty=0.
var streak=0
var perfect=0
var message=""
var flash=0.
var release=false
var record=false
var landing=0.
var impact_time=0.

func open(g,linked=false):
	relay.requested=linked
	board_before=g.hud.board
	g.school.open(g)
	g.school.choosing=false
	active=true
	retry(g)

func retry(g):
	relay.hide()
	g.sound.update(g.s,true)
	var s=FreightShift.new()
	s.custom=true
	s.operator=true
	s.weather=SKY[job]
	s.straighten(START[job])
	s.bridge=HEIGHT[job]
	s.lift=s.LOW
	s.KG[0]=MASS[job]
	if relay.chain.optics:
		s.KG[0]=relay.chain.OPTICS_MASS
		s.packs[0]=1
		s.IDS[0]="OP 512"
	s.places[0]="bridge"
	g.s=s
	g.crew=g.Crew.new()
	phase=SPOT
	splits=[]
	comparison=""
	velocity=0.
	parked=false
	level=false
	penalty=0.
	perfect=0
	streak=0
	flash=0.
	release=false
	record=false
	landing=0.
	impact_time=0.
	g.hud.buttons.clear()
	g.enter_stand()
	g.walk.wait_controls=false

func practice_bend(g):
	phase=DONE
	relay.practice=true
	relay.begin_leg(g,self)

func finished():
	return relay.stopped() if relay.on else phase==DONE

func command(g,k):
	if relay.on:
		if relay.command(g,self,k): return
		if k not in ["board","menu","cancel","lessons","rush","freight","graphics","audio"]: return
	elif k=="bridge":
		if phase==DONE: relay.begin_leg(g,self)
		elif not g.s.started: relay.requested=not relay.requested
		return
	if k in ["cancel","menu"] and g.s.started and phase!=DONE:
		g.hud.pause_run()
		return
	match k:
		"board","menu","cancel","lessons","rush","freight":
			relay.hide()
			active=false
			for key in ["click","settle","clear"]: g.sound.channels[key].pitch_scale=1.
			g.school.close(g)
			g.hud.board=board_before
			g.hud.buttons.clear()
			if k=="rush" or k=="freight": g.rush.open(g)
		"recover","reset": retry(g)
		"route","previous","next","bay3","bay1":
			if not g.s.started or phase==DONE:
				job=posmod(job+(-1 if k in ["previous","bay1"] else 1),3)
				retry(g)
		"camera":
			g.view=2 if g.view==0 else 0
			g.orbit=0.
			g.pitch=0.
			g.update_camera(0.)
		"graphics": g.graphics(not g.economy)
		"audio": g.muted=not g.muted

func rollers():
	return phase in [RECEIVE,SEND] or (relay.on and relay.leg==relay.FEED)

func goal(s):
	return distance if rollers() else (s.LOW if phase==LOWER else s.bridge)

func value(s):
	return travel if rollers() else s.lift

func decel(s):
	return 4.1-s.KG[0]*.0006 if rollers() else 3.6

func forecast(s):
	return value(s)+velocity*absf(velocity)/(2.*decel(s))-goal(s)

func limit_m():
	return [.145,.09,.115][job]

func cue(g,key,pitch):
	if g.muted: return
	var audio=g.sound.channels[key]
	audio.pitch_scale=pitch
	audio.play()

func mark(g,error):
	var clean=absf(error)<.048
	streak=streak+1 if clean else 0
	if clean: perfect+=1
	message=("PERFECT   x%d"%streak if clean else "LOCKED")+"    /    %d cm"%roundi(absf(error)*100)
	flash=.85
	cue(g,"click",1.+streak*.13)

func impact(g):
	penalty+=3. if job==1 else 1.5
	streak=0
	message="HARD STOP    +%.1f s"%(3. if job==1 else 1.5)
	flash=1.
	impact_time=.4
	g.sound.channels.settle.position=relay.sound_point(g.s) if relay.on else g.s.point(0,"lift")
	cue(g,"settle",.75)

func start_rollers(s,to):
	split(s)
	s.locks[0]=false
	s.transfer(0,to)
	assert(s.moving==0)
	distance=s.point(0,to).z-s.point(0,s.places[0]).z
	travel=0.
	velocity=0.
	phase=RECEIVE if to=="lift" else SEND
	release=true
	s.paused_actuator=true

func score(s):
	return s.elapsed+penalty-perfect*.25

func split(s):
	var index=splits.size()
	var stamp=score(s)
	if records[job].size()>index:
		comparison="%+.2f s   vs best"%(stamp-records[job][index])
	else:
		comparison="Split    %.2f s"%stamp
	splits.append(stamp)

func step(g,dt,gas,lift,brake):
	var s=g.s
	if phase==DONE: return
	if not s.started and gas==0 and lift==0: return
	s.started=true
	s.elapsed+=dt
	flash=maxf(0.,flash-dt)
	if release:
		if gas==0 and lift==0: release=false
		else: return
	if phase==SPOT and not parked:
		s.drive(dt,gas*.57,0.,brake)
		var miss=s.tug.x-4.
		if absf(miss)>6.:
			s.straighten(4.+signf(miss)*6.)
			s.speed=0.
		elif s.speed==0 and absf(miss)<=.125:
			parked=true
			s.straighten(4.)
			mark(g,miss)
	if phase==SPOT and level:
		if parked: start_rollers(s,"lift")
		return
	if not move_load(s,dt,gas if rollers() else lift,brake,g): return
	if phase==SPOT:
		level=true
		s.lift=s.bridge
		if parked: start_rollers(s,"lift")
	elif phase==LOWER:
		s.lift=s.LOW
		start_rollers(s,"cart")
	else:
		s.progress=1.
		s.tick(0.)
		s.locks[0]=true
		split(s)
		if phase==RECEIVE:
			phase=LOWER
			release=true
		else:
			phase=DONE
			landing=.72
			record=best[job]==0 or score(s)<best[job]
			if record:
				best[job]=score(s)
				records[job]=splits.duplicate()
			cue(g,"clear",1.)

			if relay.requested: relay.begin_leg(g,self)

func move_load(s,dt,force,brake,g):
	var rolling=rollers()
	var cap=(2.5-s.KG[0]*.00022) if rolling else 1.48
	var accel=decel(s) if brake else (.98 if force==0 else 2.45)
	velocity=move_toward(velocity,0. if brake else force*cap,dt*accel)
	var pos=value(s)+velocity*dt
	var bottom=0. if rolling else s.LOW
	var top=distance+.32 if rolling else s.HIGH
	var hit=pos<bottom or pos>top
	if hit:
		if phase==LOWER and pos<bottom and absf(velocity)<=.64:
			streak=0
			message="SOFT LANDING"
			flash=.85
			cue(g,"click",1.)
		if absf(velocity)>.64 and (rolling or phase==LOWER or pos>top): impact(g)
		velocity=0.
		pos=clampf(pos,bottom,top)
	if rolling:
		travel=pos
		s.progress=travel/distance
		s.paused_actuator=velocity==0.
	else:
		s.lift=pos
		s.jogging=velocity!=0.
		s.target=goal(s)
	var error=pos-goal(s)
	if velocity!=0 or absf(error)>limit_m(): return false
	if not hit: mark(g,error)
	return true

func update(g,dt,gas,lift,brake,boost=false):
	if relay.chain.learning: dt*=.5
	landing=maxf(0.,landing-dt)
	impact_time=maxf(0.,impact_time-dt)
	var count=maxi(1,ceili(dt*60.))
	for i in count:
		if relay.on: relay.advance(g,self,dt/count,gas,lift,brake,boost)
		else: step(g,dt/count,gas,lift,brake)
	if relay.on:
		relay.chain.sweep.update(self,g.s,dt,gas,brake,boost)
		if relay.leg==relay.TRUCK and g.s.tug.x>24. and not relay.stopped(): relay.coach.project(self,g.s,dt)
		relay.refresh(g.world)
		var strikes=g.road.update(g.s,dt)
		if not g.muted and not strikes.is_empty(): g.sound.road_noise(strikes)
	g.world.sync(g.s,dt,0.,brake)
	g.update_camera(dt)
	g.sound.update(g.s,g.muted,g.view==1,-g.world.wiper.rotation.x,g.world.departure)
	if not g.muted:
		if rollers(): g.sound.channels.rollers.pitch_scale=.73+.21*absf(velocity)
		elif g.s.jogging: g.sound.channels.lift.pitch_scale=.8+.19*absf(velocity)
	g.hud.queue_redraw()

# Keep the last centimetres legible without hiding the entire approach.
func needle(error,radius):
	var gap=absf(error)
	if gap<=radius: return 19.*error/radius
	return signf(error)*minf(96.,19.+77.*sqrt((gap-radius)/(4.5-radius)))

func target(h,s):
	# Project the receiving platform's two outer corners into the game HUD.
	var center=Vector3(0,s.LOW,12)
	if relay.on: center=Relay.DEST
	elif phase==RECEIVE or phase==LOWER: center=s.point(0,"lift")
	elif phase==SPOT: center.z=10.58
	var camera=h.root.camera
	for side in [-1,1]:
		var location=center+Vector3(side*1.57,.16,0)
		if camera.is_position_behind(location): continue
		var p=h.get_canvas_transform().affine_inverse()*camera.unproject_position(location)
		var ink=Color("ff7053") if impact_time>0 else h.MINT
		var a=p+Vector2(-10,-12)
		var b=p+Vector2(10,-12)
		for width in [9,5]:
			var tint=h.NAVY if width==9 else ink
			h.draw_polyline(PackedVector2Array([a,p,b]),tint,width,true)


func gauge(h,x,y,label,delta,estimate,radius,locked,positive,negative):
	var near=absf(estimate)<=radius
	var tint=h.MINT if near or locked else h.AMBER
	var guide=positive if estimate<0 else negative
	if near: guide="BRAKE"
	if locked: guide="LOCKED"
	h.words(Vector2(x-253,y),label,18,h.WHITE,true)
	h.words(Vector2(x-153,y),guide,18,tint,true)
	h.box(Rect2(x-46,y-13,198,8),Color("46576b"),3)
	h.box(Rect2(x+34,y-19,38,20),Color("20836d"),4)
	h.draw_line(Vector2(x+53,y-22),Vector2(x+53,y+4),h.MINT,2)
	var offset=needle(estimate,radius)
	h.draw_circle(Vector2(x+53+offset,y-9),7,h.WHITE)
	h.words(Vector2(x+168,y),"%.2f m"%absf(delta),18,tint,true)

func draw(h,s):
	if relay.on:
		relay.draw_run(h,s,self)
		return
	var w=h.size.x
	var x=w*.5
	var b=h.size.y
	target(h,s)
	h.box(Rect2(22,20,318,88),h.NAVY)
	h.words(Vector2(42,53),("RAMP RELAY    /    LEG 1" if relay.requested else "CARGO SPRINT     /     0%d"%(job+1)),17,h.AMBER,true)
	h.words(Vector2(42,88),"%s   /   %d kg"%[NAMES[job],MASS[job]],21,h.WHITE,true)
	h.box(Rect2(w-340,20,318,88),h.NAVY)
	h.words(Vector2(w-319,58),"%05.2f s"%s.elapsed,28,h.WHITE,true)
	h.words(Vector2(w-161,55),"GOLD   %d s"%GOLD[job],17,h.AMBER,true)
	h.words(Vector2(w-319,87),"PRECISION   -%.2f       HITS   +%.1f"%[perfect*.25,penalty],16,h.MINT,true)
	if phase==DONE:
		if landing>0: return
		var y=b*.5-199
		h.box(Rect2(x-312,y,624,398),h.NAVY,20)
		h.words(Vector2(x-282,y+46),("NEW BEST    /    " if record else "")+("GOLD" if score(s)<=GOLD[job] else "FREIGHT SECURED"),21,h.MINT,true)
		h.words(Vector2(x-282,y+106),"%.2f s"%score(s),46,h.WHITE,true)
		h.words(Vector2(x+68,y+101),"BEST    %.2f s"%best[job],22,h.AMBER,true)
		h.words(Vector2(x-282,y+149),"%d of 5 perfect stops     /     -%.2f s      /      +%.1f s impact"%[perfect,perfect*.25,penalty],19,h.WHITE)
		h.button("recover",Rect2(x-282,y+176,260,68),"R    Retry",h.MINT,h.NAVY,22)
		h.button("route",Rect2(x+2,y+176,280,68),"Next contract",Color("244257"))
		h.button("bridge",Rect2(x-282,y+318,562,62),"B    Continue to gate 08",h.AMBER,h.NAVY,21)
		h.button("rush",Rect2(x-282,y+252,260,54),"Z    Ramp Rush")
		h.button("board",Rect2(x+2,y+252,280,54),"F    Career")
		return
	h.button("rush",Rect2(22,119,189,56),"Z    Ramp Rush")
	h.button("camera",Rect2(w-211,119,189,56),"C    Loader" if h.root.view==0 else "C    Side")
	if s.started:
		h.button("recover",Rect2(22,184,189,56),"R    Retry")
		if comparison!="":
			h.box(Rect2(w-222,184,200,56),h.NAVY)
			h.draw_string(h.bold,Vector2(w-222,219),comparison,HORIZONTAL_ALIGNMENT_CENTER,200,17,h.AMBER if comparison.begins_with("+") else h.MINT)
	else:
		h.button("route",Rect2(22,184,189,56),"Next contract")
		h.button("bridge",Rect2(w-211,184,189,56),"B    Sprint only" if relay.requested else "B    Add relay",h.AMBER,h.NAVY,18)
	var top=256 if h.tall else 20
	h.box(Rect2(x-213,top,426,88),h.NAVY)
	for i in 4:
		h.box(Rect2(x-190+i*96,top+16,88,7),h.MINT if i<phase else h.AMBER if i==phase else Color("364b5e"),3)
	h.draw_string(h.bold,Vector2(x-207,top+61),message if flash>0 else "%02d    /    %s"%[phase+1,STEPS[phase]],HORIZONTAL_ALIGNMENT_CENTER,414,23,h.AMBER if flash>0 else h.WHITE)
	var y=b-(390 if h.tall else 172)
	h.box(Rect2(x-278,y,556,150),h.NAVY)
	var hint="Brake in green. Hold Fine for small corrections."
	if not s.started: hint="Brake in green. Move together or separately."
	elif release: hint="Release controls"
	elif rollers() and travel>distance+limit_m(): hint="Roll back to center"
	elif phase==LOWER: hint="Brake before touchdown to protect the load"
	elif phase==SPOT and not parked and not level: hint="Brake together or line up one at a time"
	h.draw_string(h.bold,Vector2(x-270,y+34),hint,HORIZONTAL_ALIGNMENT_CENTER,540,20,h.MINT)
	if phase==SPOT:
		gauge(h,x,y+80,"DOLLY",s.tug.x-4.,preload("res://lane.gd").stopping_point(s)-4.,.125,parked,"Forward","Reverse")
	elif rollers():
		gauge(h,x,y+92,"PALLET",travel-distance,forecast(s),limit_m(),false,"Feed","Back")
	if not rollers():
		gauge(h,x,y+(126 if phase==SPOT else 92),"LIFT",s.lift-goal(s),forecast(s),limit_m(),phase==SPOT and level,"Raise","Lower")
	var width=219 if h.tall else 186
	var left=22
	var right=w-22-width
	var low=b-108
	var high=low-94
	if rollers() or (phase==SPOT and not parked):
		h.button("w",Rect2(left,high,width,85),"W    "+("Feed" if rollers() else "Forward"),Color("204563"))
		h.button("s",Rect2(left,low,width,85),"S    "+("Back" if rollers() else "Reverse"),Color("204563"))
	if phase==LOWER or (phase==SPOT and not level):
		h.button("d",Rect2(right,high,width,85),"D    Raise",Color("204563"))
		h.button("a",Rect2(right,low,width,85),"A    Lower",Color("204563"))
	h.button("brake",Rect2(x-116,b-153,232,108) if h.tall else Rect2(right,high-87,width,77),"Space   Brake",Color("613c19"),h.AMBER,20)
	h.button("creep",Rect2(x-116,b-221,232,60) if h.tall else Rect2(left,high-87,width,77),"Shift   Fine",Color("1c3544"),h.MINT,19)
