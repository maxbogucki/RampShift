extends "res://course.gd"

# Optional continuation of Cargo Sprint. Keep the actual train and the load
# on dolly 1. The restart point is the instant the dolly was latched.
const DEST=Vector3(32.,.86,22.)
const DECK=Rect2(30.18,20.57,3.64,2.86)
const GOLD=[25.,27.,29.]
enum { TRUCK, INDEX, FEED, SIGNED }
var leg=TRUCK
var requested=false
var practice=false
var chain=preload("res://contracts.gd").new()
var coach=preload("res://dock_coach.gd").new()

func hide():
	practice=false
	super.hide()

var arrows
var waiting=true
var assists=0
var stamp=0.
var carry=0.
var clean=0
var combo=0
var best=[0.,0.,0.]
var drive_split=0.
var peak_stress=0.
var history=[[],[],[]]
var clean_best=[0.,0.,0.]
var precise_feed=false
var pb=false
var stress=0.
var bruised=false
var perfect_dock=false
var hint=""
var pulse=0.
var dock
var apron
var from_pos=[]
var from_yaw=[]
var lamps=[]
var release=false

func _init():
	gates=[Vector2(17.,16.8)]
	width=3.64
	finish=Vector2(36.,18.5)

func path(x):
	if chain.diversion.route: return chain.diversion.path(x)
	return 12.+6.5*smoothstep(4.,23.,x)

func begin_leg(g,f):
	on=true
	stamp=g.s.elapsed
	carry=f.penalty
	clean=f.perfect
	combo=f.streak
	if not scene: build(g.world)
	scene.visible=true
	restart(g,f)

func restart(g,f):
	var s=g.s
	s.busy=""
	s.moving=-1
	s.destination=""
	s.progress=0.
	s.paused_actuator=false
	s.places[0]="cart"
	s.locks[0]=true
	s.elapsed=stamp
	s.speed=0.
	s.collisions=0
	s.penalties=0
	s.straighten(4.)
	if practice: coach.start(s)
	arrows.visible=not chain.diversion.route
	if chain.diversion.route: s.straighten(-18. if chain.diversion.route==1 else -13.)
	f.penalty=carry
	f.perfect=clean
	f.streak=combo
	f.flash=0.
	f.impact_time=0.
	f.velocity=0.
	leg=TRUCK
	assists=0
	cleared.fill(0)
	reason=""
	stress=0.
	peak_stress=0.
	bruised=false
	perfect_dock=false
	precise_feed=false
	pb=false
	pulse=0.
	waiting=true
	release=true
	g.hud.holds.clear()
	g.hud.drag.clear()
	g.hud.buttons.clear()
	g.sound.update(s,true)
	g.view=0
	g.orbit=0.
	g.pitch=0.
	g.zoom=1.
	g.road.update(s,0.)
	g.world.sync(s,0.)
	refresh(g.world)
	g.update_camera(0.)

func stopped():
	return reason!="" or leg==SIGNED

func can_realign(s):
	if practice or leg!=TRUCK or stopped() or cleared.min()!=1 or s.speed!=0. or release or waiting: return false
	return absf(s.carts[0].y-finish.y)>.59 or absf(s.angles[0])>.14 or absf(s.heading)>.19

func realign(g,f):
	var s=g.s
	if not can_realign(s): return
	# Keep the tail 0.5 m beyond the gate and leave 2.5 m to brake.
	s.straighten(finish.x-2.5)
	s.tug.y=finish.y
	for i in 4: s.carts[i].y=finish.y
	assists+=1
	f.penalty+=2.
	stress=0.
	release=true
	g.hud.holds.clear()
	g.hud.drag.clear()
	g.hud.buttons.clear()
	g.road.update(s,0.)
	g.world.sync(s,0.)
	g.update_camera(0.)
	coach.project(f,s,1./60.)
	alert(g,f,"REALIGNED   +2 s",true)

func command(g,f,k):
	if chain.state!=chain.OFF and chain.command(g,f,k): return true
	match k:
		"action": realign(g,f)
		"recover": restart(g,f)
		"reset","bridge":
			if k=="bridge" and not stopped(): return true
			requested=true
			f.retry(g)
		"camera":
			if leg==TRUCK:
				g.view=1-g.view
				g.orbit=0.
				g.pitch=0.
				g.update_camera(0.)
		"cancel","menu":
			if stopped(): return false
			g.hud.pause_run()
		_: return false
	return true

func score(s,f):
	return f.score(s)-(.75 if perfect_dock else 0.)

func alert(g,f,txt,good):
	hint=txt
	pulse=1.1
	if good: f.cue(g,"click",1.35)
	else:
		g.sound.channels.settle.position=sound_point(g.s)
		f.cue(g,"settle",.8)

func sound_point(s):
	var p=s.pose(0)
	return Vector3(p.x,p.y,p.z)

func drive(g,f,dt,gas,side,brake,boost):
	var s=g.s
	# A strong heading correction on release used to swing dolly one
	# into the loader between human-paced steering taps.
	var steer=-side*.44
	if absf(side)<.02 and gas>0: steer=clampf(s.heading*.30,-.49,.49)
	var speed=s.speed
	var yaw=s.heading
	var prior_tug=s.tug
	var tracking=chain.optics and chain.diversion.route==0 and chain.state==chain.DRIVE
	if tracking: chain.drill.sample(s,self)
	var before=cleared.min()
	s.drive(dt,gas*(1.6 if boost and gas>0 else 1.),steer,brake)
	if chain.drill.active and chain.drill.anchor.is_empty():
		chain.drill.pace.record(s,dt,prior_tug,speed,brake)
	var bypass=chain.diversion
	if bypass.route:
		var prior=bypass.cleared.min()
		bypass.check_train(s)
		if bypass.reason!="": reason=bypass.reason
		elif prior==0 and bypass.cleared.min()==1: f.cue(g,"click",1.25)
	if reason=="":
		check_train(s)
		if bypass.route and reason.begins_with("Missed gate"): reason="Missed gate 2. Aim between the posts."
	elif reason.begins_with("Missed gate"):
		reason="Gate 1 is "+("left" if bypass.route==1 else "right")+" of the power cart."
	if reason!="":
		if practice:
			coach.grade(s,self)
			chain.settle(g,f)
		alert(g,f,reason,false)
		return
	if before==0 and cleared.min()==1: alert(g,f,"ALL FOUR CLEAR",true)
	# Lateral acceleration and emergency braking at high speed stress the load.
	# A short correction is safe. A sustained hard turn loses the clean bonus.
	var lateral=absf(wrapf(s.heading-yaw,-PI,PI)*speed/dt)
	var load=maxf(lateral/3.4,absf(speed)/5.4 if brake else 0.)
	stress=clampf(stress+dt*(maxf(0.,load-.74)*3.6 if load>.74 else -.85),0.,1.)
	peak_stress=maxf(peak_stress,stress)
	if tracking: chain.drill.measure(s,self,brake and absf(speed)/5.4>=lateral/3.4,speed)
	if stress>=1. and not bruised:
		bruised=true
		var cost=3. if f.job==1 else 2.
		f.penalty+=cost
		alert(g,f,"LOAD SHIFT   +%.1f s"%cost,false)
	if practice:
		var fault=chain.expired(s,self)
		if fault!="":
			reason=fault
			s.speed=0.
			coach.grade(s,self)
			chain.settle(g,f)
			alert(g,f,fault,false)
			return
		if s.speed==0. and s.tug.x>=33.:
			coach.grade(s,self)
			leg=SIGNED
			chain.settle(g,f)
			if chain.state==chain.LOST:
				alert(g,f,chain.note,false)
			else:
				f.cue(g,"clear" if coach.clean else "click",1.)
		return
	if s.speed!=0 or cleared.min()!=1: return
	var p=s.carts[0]
	var offset=p-Vector2(DEST.x,finish.y)
	if absf(offset.x)>.66 or absf(offset.y)>.59 or absf(s.angles[0])>.14 or absf(s.heading)>.19: return
	perfect_dock=offset.length()<.18 and absf(s.angles[0])<.055
	begin_index(g,f)

func begin_index(g,f):
	var s=g.s
	from_pos=[s.tug]+s.carts.duplicate()
	from_yaw=[s.heading]+s.angles.duplicate()
	drive_split=score(s,f)
	leg=INDEX
	pulse=.52
	hint="CENTERED   -0.75 s" if perfect_dock else "DOCKING"
	g.view=0
	g.orbit=0.
	g.pitch=0.
	g.zoom=1.
	f.cue(g,"click",1.23)

func advance(g,f,dt,gas,side,brake,boost):
	if stopped() or dt<=0.: return
	var s=g.s
	if release:
		if gas==0 and side==0: release=false
		if not waiting: s.elapsed+=dt
		return
	if waiting and gas==0: return
	waiting=false
	s.elapsed+=dt
	pulse=maxf(0.,pulse-dt)
	f.flash=maxf(0.,f.flash-dt)
	f.impact_time=maxf(0.,f.impact_time-dt)
	match leg:
		TRUCK: drive(g,f,dt,gas,side,brake,boost)
		INDEX:
			var u=1.-smoothstep(0.,.52,pulse)
			s.tug=from_pos[0].lerp(finish,u)
			s.heading=from_yaw[0]*(1.-u)
			for i in 4:
				s.carts[i]=from_pos[i+1].lerp(finish-Vector2(4.*(i+1),0),u)
				s.angles[i]=from_yaw[i+1]*(1.-u)
			if pulse>0.: return
			s.locks[0]=false
			s.moving=0
			s.destination="dispatch"
			s.begin("rollers",2.)
			s.paused_actuator=true
			f.distance=DEST.z-finish.y
			f.travel=0.
			f.velocity=0.
			leg=FEED
			release=true
		FEED:
			var locked=f.move_load(s,dt,gas*(.15 if boost else 1.),brake,g)
			if chain.bonus.active: chain.bonus.observe(f,dt,gas)
			if not locked: return
			precise_feed=f.perfect>clean
			s.progress=1.
			s.tick(0.)
			s.locks[0]=true
			leg=SIGNED
			if chain.bonus.active:
				chain.bonus.finish(g,f)
				return
			if f.penalty==0. and (clean_best[f.job]==0. or score(s,f)<clean_best[f.job]):
				clean_best[f.job]=score(s,f)
			pb=assists==0 and (best[f.job]==0. or score(s,f)<best[f.job])
			if pb:
				best[f.job]=score(s,f)
				history[f.job]=[stamp+carry-clean*.25,drive_split]
			f.cue(g,"clear",1.)

func build(w):
	scene=w.group(w)
	for side in [-1,1]:
		var x=gates[0].x
		var z=gates[0].y+side*width
		w.shape(scene,Vector3(x,.08,z),Vector3(.49,.16,.49),w.BLACK)
		w.shape(scene,Vector3(x,.9,z),Vector3(.18,1.75,.18),w.ORANGE)
		for y in [.45,1.1,1.6]:
			w.shape(scene,Vector3(x,y,z),Vector3(.19,.18,.19),w.WHITE)
		lamps.append(w.shape(scene,Vector3(x,1.91,z),Vector3(.19,.32,.19),w.AMBER+"+"))
		w.shape(scene,Vector3(32,.027,18.5+side*1.51),Vector3(3.86,.02,.088),w.AMBER+"+")
		w.shape(scene,Vector3(32+side*1.93,.027,18.5),Vector3(.088,.02,3.1),w.AMBER+"+")
	arrows=w.group(scene)
	for j in range(5,36,2):
		var p=Vector3(j,.047,path(j))
		var v=Vector3(1,0,path(j+1)-p.z).normalized()
		for sign_z in [-1,1]:
			w.bar(arrows,p,p-v*.68+v.cross(Vector3.UP)*.37*sign_z,.066,"29dbbf+")
	dock=w.group(scene,DEST)
	w.rollers(dock,3.6,2.81,"dispatch")
	w.add_latches(dock,"dispatch",1.3)
	w.shape(dock,Vector3(0,-.55,0),Vector3(3.44,.62,2.66),w.INK)
	apron=w.group(scene,Vector3(32,.86,20.45))
	w.rollers(apron,3.28,.99,"dispatch")
	for side in [-1,1]:
		w.shape(dock,Vector3(1.65*side,.91,1.28),Vector3(.12,2.15,.12),w.STEEL)
		lamps.append(w.shape(dock,Vector3(1.65*side,2.14,1.28),Vector3(.2,.23,.2),w.AMBER+"+"))
	w.shape(dock,Vector3(0,1.66,1.33),Vector3(3.5,.62,.12),w.INK)
	w.label(dock,"TRANSFER    /    08",Vector3(0,1.64,1.26),.34,w.WHITE,PI)
	w.batch_rigid(scene,lamps)
	w.batch_rigid(dock,lamps)
	w.batch_rigid(apron,[])

func refresh(w):
	apron.visible=leg==FEED
	for lamp in chain.diversion.lamps_a:
		lamp.material_override=w.paint(("36eabc" if chain.diversion.cleared.min()==1 else w.AMBER)+"+")
	for i in lamps.size():
		var lit=cleared.min()==1 if i<2 else leg==SIGNED
		lamps[i].material_override=w.paint(("36eabc" if lit else w.AMBER)+"+")

func guide_rect(h):
	return Rect2(h.size.x*.5-265,h.size.y-(432 if h.tall else 171),530,149)

func draw_run(h,s,f):
	var w=h.size.x
	var x=w*.5
	var b=h.size.y
	if chain.state!=chain.OFF:
		chain.draw(h,s,self,f)
		if stopped() or chain.bonus.active: return
	elif practice:
		h.box(Rect2(22,20,302,86),h.NAVY)
		h.words(Vector2(41,53),"DOCK PRACTICE    /    08",18,h.MINT,true)
		h.words(Vector2(41,87),"Unassisted bend",21,h.WHITE,true)
		h.box(Rect2(w-324,20,302,86),h.NAVY)
		h.words(Vector2(w-303,54),"CLEAN STREAK    %d"%coach.streak,18,h.WHITE,true)
		h.words(Vector2(w-303,86),"No load shift   /   All 5 clear",17,h.FAINT)
		if stopped():
			coach.results(h,s,self)
			return
	else:
		h.box(Rect2(22,20,302,86),h.NAVY)
		h.words(Vector2(41,53),"RAMP RELAY    /    "+("02" if leg==TRUCK else "03"),17,h.MINT,true)
		h.words(Vector2(41,87),"IN 421    /    %d kg"%s.KG[0],21,h.WHITE,true)
		h.box(Rect2(w-324,20,302,86),h.NAVY)
		h.words(Vector2(w-303,57),"%05.2f s"%score(s,f),27,h.WHITE,true)
		h.words(Vector2(w-153,55),"GOLD  %d s"%GOLD[f.job] if assists==0 else "ASSISTED",17,h.AMBER,true)
		h.words(Vector2(w-303,87),"CARGO   %.2f s     /     COST   +%.1f"%[stamp+carry-clean*.25,f.penalty],16,h.FAINT,true)
	if stopped():
		var y=b*.5-219
		h.box(Rect2(x-312,y,624,438),h.NAVY,18)
		var success=leg==SIGNED
		var title="NEW BEST" if pb else "DELIVERED"
		if assists: title="DELIVERED    /    ASSISTED"
		elif score(s,f)<=GOLD[f.job]: title+="    /    GOLD"
		h.words(Vector2(x-280,y+46),title if success else "DRIVE STOPPED    /    PALLET SAVED",21,h.MINT if success else h.AMBER,true)
		h.words(Vector2(x-280,y+103),"%.2f s"%score(s,f) if success else reason,33,h.WHITE,true)
		if success:
			h.words(Vector2(x+65,y+102),"Realign   +%d s"%(2*assists) if assists else "BEST   %.2f s"%best[f.job],20,h.AMBER,true)
			var first=stamp+carry-clean*.25
			h.words(Vector2(x-280,y+149),"Cargo  %.2f      Drive  %.2f      Handoff  %.2f"%[first,drive_split-first,score(s,f)-drive_split],20,h.WHITE)
			h.words(Vector2(x-280,y+185),("Centered   -0.75 s" if perfect_dock else "Dock assist")+"   /   "+("Load shifted" if bruised else "Peak stress   %d%%"%roundi(peak_stress*100))+"   /   %d perfect"%f.perfect,18,h.FAINT)
			var awards=[assists==0 and score(s,f)<=GOLD[f.job],f.penalty==0.,precise_feed]
			for i in 3:
				var left=x-280+i*189
				h.box(Rect2(left,y+206,181,47),Color("16493f") if awards[i] else Color("253549"),8)
				h.draw_string(h.bold,Vector2(left,y+236),["Gold time","No penalties","Perfect feed"][i],HORIZONTAL_ALIGNMENT_CENTER,181,18,h.MINT if awards[i] else h.FAINT)
		else:
			h.words(Vector2(x-280,y+149),"R returns to the loaded train with your cargo time.",20,h.WHITE)
			h.words(Vector2(x-280,y+185),"Steer gently. The last dolly cuts inside the turn.",18,h.FAINT)
			h.words(Vector2(x-280,y+239),"All five vehicles must pass between the lights.",18,h.FAINT)
		h.button("recover",Rect2(x-280,y+276,272,72),"R    Retry drive",h.MINT,h.NAVY,21)
		h.button("bridge",Rect2(x+8,y+276,272,72),"B    Full relay",Color("244257"))
		h.button("board",Rect2(x-280,y+358,272,58),"F    Career")
		h.button("rush",Rect2(x+8,y+358,272,58),"Z    Ramp Rush")
		return
	if chain.state==chain.OFF or chain.index==0:
		h.button("recover",Rect2(22,119,196,58),"R    Retry section" if chain.drill.active else "R    Retry drive")
	else:
		h.button("rush",Rect2(22,119,196,58),"Z    Abandon run")
	if not (waiting and chain.state==chain.DRIVE and chain.index==0):
		h.button("menu",Rect2(22,186,196,56),"Pause")
	var panel_y=guide_rect(h).position.y
	h.box(guide_rect(h),h.NAVY)
	var text_y=panel_y+38
	var info="Brake in green. Reverse to correct."
	var label="Roll onto deck 08"
	if leg==TRUCK and s.tug.x>24 and stress>.45:
		h.box(Rect2(w-230,254,208,46),h.NAVY)
		h.draw_string(h.bold,Vector2(w-230,284),"LOAD STRESS    %d%%"%roundi(100*stress),HORIZONTAL_ALIGNMENT_CENTER,208,17,h.AMBER)
	if leg==FEED and clean_best[f.job]>0.:
		h.box(Rect2(w-230,119,208,56),h.NAVY)
		h.draw_string(h.bold,Vector2(w-230,154),"Clean best   %.2f s"%clean_best[f.job],HORIZONTAL_ALIGNMENT_CENTER,208,17,h.MINT)
	if not practice and not history[f.job].is_empty():
		var delta_pb=stamp+carry-clean*.25-history[f.job][0] if leg==TRUCK else drive_split-history[f.job][1]
		h.box(Rect2(w-230,186,208,56),h.NAVY)
		h.draw_string(h.bold,Vector2(w-230,221),"%+.2f s  vs best"%delta_pb,HORIZONTAL_ALIGNMENT_CENTER,208,17,h.AMBER if delta_pb>0. else h.MINT)
	var color=h.MINT
	if leg==TRUCK:
		diagram(h,s)
		h.button("camera",Rect2(w-215,119,193,58),"C    Cab" if h.root.view==0 else "C    Chase")
		h.arrows()
		h.button("creep",Rect2(w-270,b-251,242,108) if h.tall else Rect2(w-206,b-199,184,86),"Shift   Boost",Color("613c19"),h.AMBER)
		var delta=atan2(lookahead(s),3.5)-s.heading
		label="Follow the mint arrows"
		info="Boost on straights. Ease off before braking."
		if release:
			label="Release the controls"
			info="The drive clock starts on your next throttle input."
		elif waiting:
			label="W    Drive to gate 08" if not h.touch_ui() else "Drive to gate 08"
			info="Cargo time saved. Keep all four dollies clear."
		elif absf(delta)>.07: label="Ease right" if delta>0 else "Ease left"
		if practice and not waiting: info="Keep the pallet steady. Brake in green."
		if practice and waiting and not release:
			label="Steer right, then straighten"
			info="Stop dolly 1 in the box. Brake when green."
		if chain.state==chain.DRIVE and not release:
			if waiting: label=chain.RULE[chain.index]+"   /   +%d"%chain.base_pay()
			info="Within 18 cm earns 100 extra points." if waiting else chain.TIPS[chain.index]
		var route=chain.diversion.route
		if route and not release:
			if waiting:
				label=("Stop within %d s"%chain.limit_seconds() if chain.index==0 else chain.RULE[chain.index])+"   /   +%d"%chain.base_pay()
			info="Gate 1 left of power cart, then 2." if route==1 else "Gate 1 right of power cart, then 2."
			if s.tug.x>8: info="Gate 2   /   Straighten for deck 08."
			if chain.learning and waiting:
				label="Practice   /   Turn right from the start"
				info="The orange ring marks the vehicle at risk."
		if chain.optics and waiting and not release:
			info="Keep stress below 30%. Brake without boost."
		if s.tug.x>24:
			# Compute the signed longitudinal gap from the same ghost as the side cue.
			var gap=-coach.offset.x
			# The wet contract uses a circle, so lateral error narrows the brake window.
			var window=.6
			if chain.heavy(): window=sqrt(maxf(0.,.16-coach.offset.y*coach.offset.y))
			info=coach.description()
			if can_realign(s):
				label="Dolly 1 is off line"
				info="Correct manually for gold or realign with help." if assists==0 else "Realign again or steer back onto the line."
				var bounds=Rect2(x-170,378,340,80) if h.tall else Rect2(22,254,234,70)
				h.button("action",bounds,"E    Realign   +2 s",h.AMBER,h.NAVY,20)
			elif release:
				label="Release the controls"
				info="Gate saved. Drive straight and brake in green."
			elif coach.blocked: label="Stop before contact"
			elif chain.heavy() and window<.01:
				label="Steer right" if coach.offset.y<0 else "Steer left"
			elif absf(gap)<window and absf(s.speed)>.12:
				label="BRAKE NOW" if chain.in_box(coach) else "Brake   /   off line"
			elif gap< -window: label="Reverse slowly"
			elif gap<window: label="Straighten at the mark"
			elif absf(delta)<.07: label="Line up dolly 1"
			if can_realign(s):
				var side=s.carts[0].y-finish.y
				var note="%.2f m %s of line"%[absf(side),"left" if side<0 else "right"] if absf(side)>.59 else "Straighten the tug and dolly"
				h.draw_string(h.bold,Vector2(x-250,panel_y+121),note,HORIZONTAL_ALIGNMENT_CENTER,500,20,h.AMBER)
			else:
				if chain.heavy() and window<.01:
					h.draw_string(h.bold,Vector2(x-250,panel_y+121),"OUTSIDE 40 cm TARGET",HORIZONTAL_ALIGNMENT_CENTER,500,18,h.AMBER)
				else:
					f.gauge(h,x,panel_y+121,"STOP",-gap,-gap,window,false,"Forward","Reverse")
		else:
			h.box(Rect2(x-232,panel_y+101,464,13),Color("31455a"),4)
			h.box(Rect2(x-232,panel_y+101,464*stress,13),Color("fa7145") if stress>.6 else h.AMBER,4)
			if chain.optics:
				var edge=x-232+464*chain.STRESS_LIMIT
				h.box(Rect2(edge,panel_y+101,x+232-edge,13),Color("893736"),3)
				h.draw_line(Vector2(edge,panel_y+97),Vector2(edge,panel_y+118),h.WHITE,3)
				if stress>.15:
					label="Ease off boost"
					color=h.AMBER
			h.words(Vector2(x-232,panel_y+136),"STRESS    /    30% LIMIT" if chain.optics else "LOAD STRESS",14,h.FAINT,true)
			h.words(Vector2(x+135,panel_y+136),"%.1f km/h"%(s.speed*3.6),14,h.WHITE,true)
			if stress>.45: label="Ease off the boost"
			elif not practice and s.tug.x>=19. and absf(s.heading)<.2:
				info="Straight ahead. Boost now, then coast."
		if stress>.45 or label.begins_with("Brake   /") or coach.blocked and s.tug.x>24: color=h.AMBER
	else:
		f.target(h,s)
		h.button("w",Rect2(22,b-198,185,82),"W    Feed",Color("204563"))
		h.button("s",Rect2(22,b-107,185,82),"S    Back",Color("204563"))
		h.button("creep",Rect2(w-207,b-198,185,82),"Shift   Fine",Color("1c3544"),h.MINT)
		if release: info="Release the controls before feeding"
		elif leg==FEED and f.velocity==0 and f.travel==0:
			info="Use Feed to send the load off dolly 1."
		if f.travel>f.distance+f.limit_m(): label="Roll back to center"
		if leg==FEED: f.gauge(h,x,panel_y+121,"PALLET",f.travel-f.distance,f.forecast(s),f.limit_m(),false,"Feed","Back")
		if f.flash>0: label=f.message
	h.button("brake",Rect2(w-270,b-133,242,108) if h.tall and leg==TRUCK else Rect2(w-207,b-107,185,82),"Space   Brake")
	if pulse>0 and label!="BRAKE NOW" and not can_realign(s) and (s.tug.x<28 or leg!=TRUCK or bruised or assists>0): label=hint
	var sweep=chain.sweep
	if chain.drill.active and waiting and not release:
		label="Drive to resume" if not chain.drill.anchor.is_empty() else "Steer right, then straighten"
		info="Orange ring marks your last peak." if not chain.drill.anchor.is_empty() else "Stay under 30%. Coast before braking."
	if sweep.body>=0:
		label=sweep.vehicle()+"   /   "+sweep.instruction()
		info="If steering released   /   Gate %d risk in %.1f s"%[sweep.gate,sweep.seconds*(2. if chain.learning else 1.)]
		color=Color("ff9867")
	h.draw_string(h.bold,Vector2(x-252,text_y),label,HORIZONTAL_ALIGNMENT_CENTER,504,23,color)
	h.draw_string(h.font,Vector2(x-253,text_y+37),info,HORIZONTAL_ALIGNMENT_CENTER,506,18,h.WHITE)

# Route strip with the actual centres and articulation of the entire train.
# +x points to the right of the strip, +z goes down toward the receiving deck.
func diagram(h,s):
	var center=Vector2(h.size.x*.5,309 if h.tall else 74)
	h.box(Rect2(center-Vector2(215,53),Vector2(430,106)),h.NAVY)
	var origin=center-Vector2(98,110)
	var scale_m=7.7
	var line=PackedVector2Array()
	var bypass=chain.diversion
	if bypass.route:
		origin=center-Vector2(7,87)
		scale_m=5.35
		h.draw_rect(Rect2(origin+bypass.CART.position*scale_m,bypass.CART.size*scale_m),h.AMBER)
		for k in [-1,1]:
			h.draw_circle(origin+(bypass.gates[0]+Vector2(0,k*bypass.width))*scale_m,3,h.MINT if bypass.cleared.min()==1 else h.AMBER)
		for j in 2:
			h.words(origin+Vector2([6,17][j]*scale_m-5,54),str(j+1),14,h.WHITE,true)
	for i in range(-18 if bypass.route else 4,37):
		line.append(origin+Vector2(i,path(i))*scale_m)
	h.draw_polyline(line,Color("4e8f90"),3.,true)
	h.draw_rect(Rect2(origin+Vector2(30,17)*scale_m,Vector2(4,3)*scale_m),h.AMBER,false,2.)
	for k in [-1,1]:
		h.draw_circle(origin+(gates[0]+Vector2(0,k*width))*scale_m,4,h.MINT if cleared.min()==1 else h.AMBER)
	for i in range(4,-1,-1):
		var p=s.tug if i==0 else s.carts[i-1]
		var a=s.heading if i==0 else s.angles[i-1]
		var size=s.TUG_SIZE if i==0 else s.DOLLY_SIZE
		var tint=h.WHITE if i==0 else h.AMBER if i==1 else h.MINT if cleared[i] else Color("849aac")
		h.draw_set_transform(origin+p*scale_m,a,Vector2.ONE)
		h.draw_rect(Rect2(-size*scale_m,size*scale_m*2.),tint,i<2,-1. if i<2 else 2.)
	h.draw_set_transform(Vector2.ZERO)
	if chain.drill.active and chain.drill.anchor.is_empty():
		chain.drill.pace.diagram(h,s,origin,scale_m)
	if chain.drill.active and not chain.drill.anchor.is_empty():
		var ring=origin+chain.drill.previous*scale_m
		if Rect2(center-Vector2(204,42),Vector2(408,84)).has_point(ring):
			h.draw_arc(ring,9.,0,TAU,24,Color("ff8847"),3.,true)
	if s.tug.x>24 and not coach.blocked:
		var projected=origin+(Vector2(DEST.x,finish.y)+coach.offset)*scale_m
		if Rect2(center-Vector2(205,43),Vector2(410,86)).has_point(projected):
			h.draw_arc(projected,7,0,TAU,24,h.MINT if chain.in_box(coach) else h.WHITE,2.,true)
	if bypass.route:
		chain.sweep.draw(h,origin,scale_m)
		h.words(center+Vector2(-195,39),"1   %d/5      2   %d/5"%[bypass.cleared.count(1),cleared.count(1)],15,h.MINT,true)
	else: h.words(center+Vector2(-190,36),"GATE    %d / 5"%cleared.count(1),14,h.MINT,true)
