extends RefCounted

# Horizontal coordinates are x along the fuselage and z out from the port door.
const LOW = 0.86
const HIGH = 4.32
const LANE = 12.0
const DEPOT = -26.0
const Career=preload("res://career.gd")
var flight=0
var atlas=false
var custom=false
var LIMIT=600.0
var weather="Night"
var speed_limit=0.
var overspeed=false
var speeding_time=0.
var start_job=0
var KG = [2210, 1850, 2630, 2400, 2200, 1800]
var packs=[0,1,0,1,0,2]
var IDS = ["IN 421", "IN 807", "IN 356", "AX 102", "AX 644", "AX 901"]
const BAYS = [1,2,3,3,2,1]
const SLOTS = ["A", "B", "C"]
const TUG_SIZE = Vector2(1.56,1.05)
const DOLLY_SIZE = Vector2(1.7,1.32)
const BLOCKS = [
	Rect2(-45,14.4,25,16),Rect2(-36,6,12,3.6),
	Rect2(6,6.4,6.4,3.1),Rect2(13,3,5,3),
	Rect2(-31.16,25.84,.32,.32),Rect2(16.84,25.84,.32,.32),
	Rect2(37.84,25.84,.32,.32),Rect2(-2.78,4.04,.55,4.2),
	Rect2(1.8,3.42,.83,2.54)
]
const DECK = Vector2(0,8.45)
const BRIDGE = Vector2(0,4.35)
var tug := Vector2(4, LANE)
var heading := 0.0
var carts := [Vector2(0, LANE),Vector2(-4, LANE),Vector2(-8, LANE),Vector2(-12, LANE)]
var angles := [0.0,0.0,0.0,0.0]
var speed := 0.0
var auto_brake=false
var steering := 0.0
var centering := 0.0
var lift := HIGH
var bridge := HIGH
var loader := Vector2.ZERO
var loader_yaw=0.
var loader_turn=0.
var loader_distance=0.
var incoming
var loader_driving=false
var release_time:=0.
var start_support:=0.

var dock_offset:=0.
var precision=false
var jogging=false
var arrival=false
var cones:=1.
var chocks:=1.
var door := 1.0
var locks := [true,true,true,true,true,true]
var places := ["air","air","air","rack","rack","rack"]
var elapsed := 0.0
var penalties := 0
var collisions := 0
var started := false
var job := 0
var collected := 0
var busy := ""
var progress := 0.0
var duration := 1.0
var target := 0.0
var moving := -1
var destination := ""
var message := ""
var notice := 0.0
var contact := false
var assisted := false
var operator := false
var confirmed_unit := -1
var paused_actuator := false
var finished := false
var initial_height := 0.0

func _init(index:=0):
	flight=index
	atlas=index in [2,4,5]
	var spec=Career.FLIGHTS[index]
	weather=spec.sky
	if index==2: packs=[2,0,2,2,2,2]
	elif index==4: packs=[1,2,0,1,1,1]
	LIMIT=float(spec.limit)
	KG=spec.mass.duplicate()
	speed_limit=Career.LIMITS[index]
	if index!=0:
		for i in 6:
			IDS[i]=("IN " if i<3 else "AX ")+str(100+((index*173+i*79)%900))
	if spec.phase==1:
		job=3
		places=["cart","cart","cart","rack","rack","rack"]
		straighten(12.)
		lift=LOW
	elif spec.phase==2:
		job=3
		collected=3
		places=["store","store","store","cart","cart","cart"]
		straighten(DEPOT+4)
		lift=LOW
	elif index==5:
		straighten(-6.)
		loader.y=1.
		lift=LOW
		bridge=3.55
	start_job=job

# The last part of docking seats the support feet. Withdrawal runs the
# sequence in reverse, with the wheels stationary until all feet are up.
func support() -> float:
	if busy=="dock":
		if target==0.: return smoothstep(.74,1.,progress)
		return start_support*(1.-smoothstep(0.,.24,progress))
	if loader!=Vector2.ZERO: return 0.
	return 1.-smoothstep(0.,.42,release_time)

func wet():
	return weather in ["Rain","Storm"]

func set_precision(on):
	precision=on
	jogging=false
	if not started:
		if on and not operator: toggle_operator()
		if not incoming and loader.y>.9: loader.x=.22 if on else 0.

func manual_dock():
	return precision and operator and busy=="" and not assisted and parked() and plan(true)[1]=="dock"

func jog(dt,forward,side):
	jogging=false
	if not manual_dock(): return false
	speed=0.
	steering=move_toward(steering,0.,dt*5.6)
	if forward==0 and side==0: return true
	if not withdrawal_clear():
		warn("Move the train clear before docking")
		return true
	started=true
	var before=loader
	notice=0.
	if job<6:
		var x=clampf(loader.x-side*dt*.17,-.26,.26)
		if loader.y<.14: x=clampf(x,-.035,.035)
		var limit=.14 if absf(x)>.035 else .025
		loader=Vector2(x,clampf(loader.y-forward*dt*.38,limit,1.))
		if forward>0 and loader.y<=.141 and absf(x)>.035:
			warn("Center with A / D before closing the gap")
	else:
		# Reversing a departure jog first returns to the sill, then
		# puts the pads down. A released control freezes either motion.
		if forward>0 and loader.y==0 and release_time>0:
			release_time=maxf(0.,release_time-dt)
			jogging=true
			return true
		if forward<0 and support()>0:
			release_time=minf(.42,release_time+dt)
			jogging=true
			return true
		loader.y=clampf(loader.y-forward*dt*.38,0.,.88)
	jogging=loader!=before
	return true

func toggle_operator():
	operator=not operator
	assisted=false
	if not incoming and not started and not arrival and start_job==0 and flight!=5:
		straighten(-6.0 if operator else 4.0)
		loader=Vector2(0.,1.0 if operator else 0.0)
		bridge=3.55 if operator else HIGH
		lift=LOW if operator else HIGH
	warn("Operator   /   Hold E to run machinery" if operator else "Guided   /   Tap E for each move")

func xyz(p: Vector2,h: float) -> Vector3:
	return Vector3(p.x,h,p.y)

func point(i:int, place:String) -> Vector3:
	match place:
		"air": return Vector3(3.1 + (BAYS[i]-1)*2.6,HIGH,0)
		"bridge": return xyz(BRIDGE+loader,bridge)
		"lift": return xyz(DECK+loader,lift)
		"cart": return xyz(carts[i%3],LOW)
		"rack": return Vector3(DEPOT-i%3*4,LOW,8)
	return Vector3(DEPOT-i%3*4,LOW,16)

func pose(i:int) -> Vector4:
	var src:String = places[i]
	var p := point(i,src)
	var a:float = PI/2 if src=="air" else (angles[i%3] if src=="cart" else 0.0)
	if i==moving:
		var end := point(i,destination)
		var t := smoothstep(.16,.84,progress) if src=="rack" or destination=="store" else smoothstep(0,1,progress)
		if src=="air" or destination=="air":
			var inward := destination=="air"
			var u := 1-progress if inward else progress
			var middle := Vector3(0,HIGH,0)
			p=point(i,"air").lerp(middle,smoothstep(0,.42,u)).lerp(point(i,"bridge"),smoothstep(.56,1,u))
			a=PI/2*(1-smoothstep(0.39,0.59,u))
		else:
			p=p.lerp(end,t)
			a=lerp_angle(a,angles[i%3] if destination=="cart" else 0.0,t)
	return Vector4(p.x,p.y,p.z,a)

func payload(departure:=false) -> Vector2:
	var mass:=0.0
	var moment:=0.0
	for i in 6:
		if (i>=3 if departure else places[i]=="air"):
			mass+=KG[i]
			moment+=KG[i]*(BAYS[i]-2)*2.6
	return Vector2(mass,moment/maxf(1,mass))

func valid_load() -> bool:
	var w:=payload()
	return w.x<=7200 and absf(w.y)<=0.4 and not locks.has(false) and places==["store","store","store","air","air","air"]

func report_seconds() -> int:
	return ceili(elapsed)

func freight_points() -> int:
	return (job-start_job)*150

func time_points() -> int:
	var margin:=int(LIMIT)-report_seconds()
	if margin<0: return margin*2
	return margin if finished else 0

func score() -> int:
	return maxi(0,freight_points()+time_points()-penalties)

func warn(s:String):
	message=s
	notice=2.4
	return false

func parked() -> bool:
	return absf(speed)<0.025

func secured() -> bool:
	for i in 6:
		if places[i]=="cart" and not locks[i]: return false
	return true

func aligned(i:int,x:float) -> bool:
	return absf(angles[i%3])<0.05 and carts[i%3].distance_to(Vector2(x,LANE))<0.13

func begin(kind:String,seconds:float,to:=0.0):
	started=true
	notice=0
	if kind=="dock": start_support=support()
	busy=kind
	progress=0
	target=to
	duration=maxf(0.1,seconds)
	match kind:
		"door": initial_height=door
		"lift": initial_height=lift
		"bridge": initial_height=bridge
		"dock":
			initial_height=loader.y
			dock_offset=loader.x
	return true

func axis(kind:String,to:float):
	if incoming: return false
	if busy!="" or finished or assisted: return false
	if not parked(): return warn("Stop the tug first")
	if kind in ["cones","chocks"]:
		if not arrival or door>0. or loader.y<.9 or not withdrawal_clear(): return warn("Clear the stand first")
		var step=plan()
		if step[1]!=kind or step[2]!=to: return warn("Follow the stand sequence")
		return begin(kind,9.8 if kind=="cones" else 4.9,to)
	if kind=="door":
		if to>0 and (chocks<1. or cones<1. or loader.y<.9): return warn("Prepare the stand first")
		if to==0 and (not valid_load() or loader.y<0.9): return warn("Check manifest and withdraw loader")
		return begin(kind,2.8,to)
	if kind=="dock":
		if precision and operator:
			if to==0 and (absf(loader.x)>.035 or loader.y>.065): return warn("A / D center   •   W to within 6 cm")
			if to>0 and loader.y<.84: return warn("Hold S to withdraw at least 84 cm")
		if not withdrawal_clear(): return warn("Move the entire train clear")
		if places.has("bridge") or places.has("lift"): return warn("Clear both platforms")
		if door<1: return warn("Open cargo door")
		return begin(kind,.53 if precision and operator else 2.0,to)
	if arrival and door<1.: return warn("Open cargo door first")
	if kind not in ["lift","bridge"] or to>HIGH or to<LOW: return warn("Outside platform travel")
	var current:=lift if kind=="lift" else bridge
	if places.has(kind) and not locks[places.find(kind)]: return warn("Set the platform stops")
	if kind=="bridge" and to<3.5: return warn("Bridge lower limit")
	if kind=="lift" and loader.y>0: return warn("Dock loader first")
	return begin(kind,absf(current-to)/.89+.25,to)

func confirm_bay(bay:int):
	if busy!="" or finished or not parked() or not operator: return false
	if job<3 or job>5 or places[job]!="bridge" or confirmed_unit==job: return false
	for i in 6:
		if places[i]=="air" and BAYS[i]==bay: return warn("Bay occupied   /   Check Cargo")
	if BAYS[job]!=bay: return warn("Wrong bay for "+IDS[job]+"   /   Check Cargo")
	confirmed_unit=job
	notice=0
	return true

func transfer(i:int,to:String):
	if finished or busy!="" or assisted or not parked(): return warn("Wait for a full stop")
	var src:String=places[i]
	if locks[i]: return warn("Release restraints")
	if to in ["bridge","lift"] and places.has(to): return warn("Platform occupied")
	var route := [src,to]
	if route.has("air"):
		if not route.has("bridge") or door<1 or loader!=Vector2.ZERO or absf(bridge-HIGH)>0.01: return warn("Align bridge with open door")
		for j in 6:
			if places[j]=="air" and j!=i and BAYS[j]<=BAYS[i]: return warn("Position blocked")
		if to=="air" and operator and confirmed_unit!=i: return warn("Confirm the assigned bay")
		if to=="air" and (KG[i]>3000 or payload().x+KG[i]>7200): return warn("Payload limit")
	elif route.has("bridge"):
		if not route.has("lift") or absf(bridge-lift)>0.01: return warn("Match platform heights")
	elif route.has("cart"):
		if route.has("lift"):
			if not aligned(i,0) or lift!=LOW or loader!=Vector2.ZERO: return warn("Align dolly and lower lift")
		elif not (route.has("rack") or route.has("store")) or not aligned(i,DEPOT-i%3*4): return warn("Align with warehouse")
		if to=="cart":
			for j in 6:
				if places[j]=="cart" and j%3==i%3: return warn("Dolly occupied")
	else: return warn("No roller connection")
	moving=i
	destination=to
	var seconds:=3.85 if route.has("rack") or route.has("store") else 2.65
	if route.has("air"): seconds=5.8+(BAYS[i]-1)*1.1
	return begin("rollers",seconds)

func withdrawal_clear() -> bool:
	var swept=Rect2(-1.86,2.5,3.72,9.01).grow_individual(.26,0.,.26,0.)
	if swept.grow(1.72).has_point(tug): return false
	for c in carts:
		if swept.grow(2.15).has_point(c): return false
	return true

# A vehicle and an apron obstacle must overlap on all four separating axes.
func overlaps(p:Vector2,forward:Vector2,extents:Vector2,box:Rect2) -> bool:
	var delta:=box.get_center()-p
	var half:=box.size*.5
	var side:=forward.orthogonal()
	var span:=forward.abs()*extents.x+side.abs()*extents.y
	if absf(delta.x)>=span.x+half.x or absf(delta.y)>=span.y+half.y: return false
	return (absf(delta.dot(forward))<extents.x+half.dot(forward.abs())
		and absf(delta.dot(side))<extents.y+half.dot(side.abs()))

func blocked(p:Vector2,extents:Vector2,angle:=0.0) -> bool:
	var forward:=Vector2.from_angle(angle)
	var span:=forward.abs()*extents.x+forward.orthogonal().abs()*extents.y
	if p.x < -51+span.x or p.x>41-span.x or p.y<2.7+span.y or p.y>30-span.y: return true
	if overlaps(p,forward,extents,Rect2(loader.x-1.86,2.51+loader.y,3.72,7.98)): return true
	for box in BLOCKS:
		if overlaps(p,forward,extents,box): return true
	return false

func train_mass() -> float:
	var kg:=0.0
	for i in 6:
		if places[i]=="cart": kg+=KG[i]
	return kg

# Each drawbar pivots on the preceding vehicle's rear coupling.
func rear_pin(index:int) -> float:
	return 1.48 if index==0 else 1.67

func drive(dt:float,gas:float,turn:float,brake:bool):
	if finished or busy!="": return
	if not secured():
		if gas!=0: warn("Latch dolly restraints")
		return
	steering=move_toward(steering,turn,dt*(5.6 if turn==0 else 4.1))
	if gas!=0: started=true
	if speed==0 and gas==0: return
	var mass_ratio:=train_mass()/7200.0
	var acceleration:=2.2/(1.0+.46*mass_ratio)
	if brake: acceleration=7.2/(1.0+.25*mass_ratio)
	elif gas==0: acceleration=3.5/(1.0+.38*mass_ratio)
	elif absf(speed)>absf(gas)*4.5: acceleration=2.6
	if wet() and (brake or gas==0): acceleration*=.76
	speed=move_toward(speed,0 if brake else gas*4.5,dt*acceleration)
	if speed==0: return
	var h:=wrapf(heading-tan(steering*.545)*speed*dt/1.96,-PI,PI)
	var p:=tug+Vector2.from_angle(h)*speed*dt
	var chain:=[p]
	var yaw:=[h]
	var hit:=blocked(p,TUG_SIZE,h)
	for i in 4:
		var offset:=rear_pin(i)
		var pin:Vector2=chain[i]-Vector2.from_angle(yaw[i])*offset
		var a:float=(pin-carts[i]).angle()
		a=wrapf(a,-PI,PI)
		var c:Vector2=pin-Vector2.from_angle(a)*(4.-offset)
		var size:=TUG_SIZE if i==0 else DOLLY_SIZE
		var relative:Vector2=(c-chain[i]).rotated(-yaw[i])
		var axis:=Vector2.from_angle(a-yaw[i])
		hit=hit or blocked(c,DOLLY_SIZE,a) or overlaps(relative,axis,DOLLY_SIZE,Rect2(-size,2.*size))
		chain.append(c)
		yaw.append(a)
	if hit:
		if not contact:
			collisions+=1
			penalties+=30
		contact=true
		speed=0
		assisted=false
		warn("Clearance stop   /   -30   /   Recover with R")
		return
	contact=false
	tug=chain.pop_front()
	heading=yaw.pop_front()
	carts=chain
	angles=yaw

# A short guided alignment correction before driving. Approach the lane
# from the actual pose and reconstruct the hitch chain at each substep.
func center_train(dt:float):
	var remaining:=maxf(0.,centering-dt)
	var ratio:=smoothstep(0.,.54,remaining)/smoothstep(0.,.54,centering)
	centering=remaining
	var p:=Vector2(tug.x,LANE+(tug.y-LANE)*ratio)
	var h:=heading*ratio
	var points:=[]
	var directions:=[]
	var lead:=p
	var hit:=blocked(p,TUG_SIZE,h)
	for i in 4:
		var angle:float=angles[i]*ratio
		var offset:=rear_pin(i)
		lead-=Vector2.from_angle(h if i==0 else directions.back())*offset
		lead-=Vector2.from_angle(angle)*(4.-offset)
		hit=hit or blocked(lead,DOLLY_SIZE,angle)
		points.append(lead)
		directions.append(angle)
	if hit:
		assisted=false
		warn("Lane obstructed   /   Recover with R")
		return
	heading=h
	tug=p
	carts=points
	angles=directions
	steering*=ratio
	contact=false

func straighten(x:float):
	auto_brake=false
	steering=0.
	centering=0.
	contact=false
	heading=0
	tug=Vector2(x,LANE)
	for i in 4:
		angles[i]=0.0
		carts[i]=tug-Vector2(4*(i+1),0)

func can_assist() -> bool:
	if absf(heading)>.095 or absf(tug.y-LANE)>.29: return false
	for i in 4:
		if absf(angles[i])>.095 or absf(carts[i].y-LANE)>.29: return false
	return true

func recover():
	if finished: return
	if busy!="":
		warn("Finish the current move first")
		return
	if not secured():
		warn("Latch the dolly before recovery")
		return
	if not started or (parked() and not contact and can_assist() and absf(heading)<.001 and absf(tug.y-LANE)<.001 and angles.all(func(a):return absf(a)<.001) and tug.x>=-31 and tug.x<=16):
		warn("Already on the lane   /   No penalty")
		return
	penalties+=50
	speed=0
	assisted=false
	straighten(-6 if loader.y>0 else clampf(tug.x,-31,16))
	warn("Train straightened   /   -50")

func tick(dt:float,engaged:=true):
	notice=maxf(0,notice-dt)
	if started and not finished:
		elapsed+=dt
		var fast=speed_limit>0 and absf(speed)*3.6>speed_limit+.1 and train_mass()>0
		if fast:
			speeding_time+=dt
			if speeding_time>.45 and not overspeed:
				overspeed=true
				penalties+=25
				warn("Cargo speed exceeded   /   -25")
		else:
			speeding_time=0.
			overspeed=false
	paused_actuator=operator and busy!="" and not engaged
	if busy=="" or paused_actuator: return
	progress=minf(1,progress+dt/duration)
	var weight:=smoothstep(0,1,progress)
	match busy:
		"chocks": chocks=progress if target>0 else 1.-progress
		"cones": cones=progress if target>0 else 1.-progress
		"door": door=lerpf(initial_height,target,weight)
		"lift": lift=lerpf(initial_height,target,weight)
		"bridge": bridge=lerpf(initial_height,target,weight)
		"dock":
			if target==0.: weight=smoothstep(0.,.74,progress)
			elif start_support>0: weight=smoothstep(.24,1.,progress)
			loader.x=lerpf(dock_offset,0.,weight)
			loader.y=lerpf(initial_height,target,weight)
	if progress<1: return
	match busy:
		"rollers":
			places[moving]=destination
			moving=-1
		"door":
			door=target
			finished=not arrival and door==0 and valid_load()
		"chocks":
			chocks=target
			finished=chocks==0 and door==0 and cones==0 and valid_load()
		"cones": cones=target
		"lift": lift=target
		"bridge": bridge=target
		"dock":
			loader=Vector2(0.,target)
			release_time=0. if target==0 else .42
	busy=""

# The action card and the accessible single-button control share the same plan.
func plan(ignore_speed:=false) -> Array:
	if finished: return ["Shift complete","done"]
	if incoming: return ["Drive the high loader","approach"]
	if not parked() and not assisted and not ignore_speed: return ["Brake to stop","stop"]
	if arrival and job==0 and door<1.:
		if not withdrawal_clear(): return ["Clear the loader","drive",-6.]
		if chocks<1.: return ["Position chocks","chocks",1.]
		if cones<1.: return ["Set out cones","cones",1.]
		return ["Open cargo door","door",1.]
	if job==6:
		if tug.x>-4 or not withdrawal_clear(): return ["Clear the loader","drive",-6.0]
		if loader.y<0.9: return ["Withdraw loader","dock",1.0]
		if arrival and door==0:
			if cones>0: return ["Collect cones","cones",0.]
			return ["Collect chocks","chocks",0.]
		return ["Close cargo door","door",0.0]
	var i:=job
	var src:String=places[i]
	if job==3 and collected<3:
		for j in range(collected,3):
			if places[j]!="store" or not locks[j]:
				i=j
				break
			if places[j+3]=="rack" or (places[j+3]=="cart" and not locks[j+3] and collected<3):
				i=j+3
				break
		src=places[i]
	var inbound:=i<3
	var warehouse:=src=="rack" or (src=="cart" and inbound and job>=3)
	var cart:=i%3+1
	if src=="cart" and not locks[i] and ((inbound and job<3) or (not inbound and aligned(i,DEPOT-i%3*4))):
		return ["Latch dolly %d"%cart,"lock",i]
	if src=="store" or (src=="air" and not inbound):
		return ["Secure bay %s"%SLOTS[BAYS[i]-1] if src=="air" else "Secure warehouse rack","lock",i]
	if warehouse and not aligned(i,DEPOT-i%3*4):
		return ["Reverse to freight shed","drive",DEPOT+4,i%3]
	if not inbound and src=="cart" and not aligned(i,0):
		if not locks[i]: return ["Latch dolly %d"%cart,"lock",i]
		return ["Line up dolly %d"%cart,"drive",cart*4.0,i%3]
	if not warehouse:
		if loader.y!=0:
			if not withdrawal_clear(): return ["Clear the loader","drive",-6.]
			return ["Dock loader","dock",0.0]
		if bridge!=HIGH: return ["Raise bridge","bridge",HIGH]
		var high:bool=(src in ["air","bridge"] and inbound) or (src=="lift" and not inbound)
		var low:bool=(src=="cart" and not inbound) or (src=="lift" and inbound)
		if (high and lift!=HIGH) or (low and lift!=LOW):
			if src=="lift" and not locks[i]: return ["Set platform stops","lock",i]
			return ["Raise lift" if high else "Lower lift","lift",HIGH if high else LOW]
		if inbound and src=="lift" and not aligned(i,0):
			return ["Line up dolly %d"%cart,"drive",cart*4.0,i%3]
	if operator and not inbound and src=="bridge" and confirmed_unit!=i:
		return ["Select assigned bay","bay",i]
	if locks[i]:
		var location={"air":"bay "+SLOTS[BAYS[i]-1],"cart":"dolly "+str(cart),"lift":"lift","rack":"rack","bridge":"bridge"}[src]
		return ["Release %s restraints"%location,"unlock",i]
	var to:String=({"air":"bridge","bridge":"lift","lift":"cart","cart":"store"} if inbound else {"rack":"cart","cart":"lift","lift":"bridge","bridge":"air"})[src]
	var label={"air":"bay "+SLOTS[BAYS[i]-1],"cart":"dolly "+str(cart),"lift":"lift","bridge":"bridge","store":"warehouse"}[to]
	return ["Roll to "+label,"roll",i,to]

func action():
	if busy!="" or finished: return
	started=true
	notice=0
	if incoming:
		incoming.engage(self)
		return
	if assisted:
		assisted=false
		return
	var step:=plan()
	match step[1]:
		"stop": auto_brake=true
		"drive":
			if operator:
				warn("Drive with W / S   •   Hold Shift to creep")
				return
			if not can_assist():
				warn("Off lane   /   Tools > Recover or R")
				return
			if not secured(): return
			centering=.54 if absf(steering)>.0001 or absf(tug.y-LANE)>.0001 or absf(heading)>.0001 or angles.any(func(a):return absf(a)>.0001) else 0.
			speed=0.
			assisted=true
			target=step[2]
		"bay": warn("Select bay 1 / 2 / 3   •   M for manifest")
		"roll": transfer(step[2],step[3])
		"unlock": locks[step[2]]=false
		"lock":
			var i:int=step[2]
			locks[i]=true
			if i>=3 and places[i]=="cart" and collected==i-3: collected+=1
			if (i<3 and places[i]=="cart") or (i>=3 and places[i]=="air"): job+=1
		_: axis(step[1],step[2])

func update(dt:float,gas:=0.0,turn:=0.0,brake:=false,engaged:=true):
	if incoming:
		incoming.advance(self,dt,gas,turn,brake)
		return
	if gas!=0 or turn!=0 or brake: assisted=false
	if assisted:
		if centering>0:
			center_train(dt)
			tick(dt,engaged)
			return
		var gap:=target-tug.x
		var cap=speed_limit/3.6 if speed_limit>0 and train_mass()>0 else 4.5
		gas=signf(gap)*minf(cap,sqrt(absf(gap)*3.8))/4.5
		if absf(gap)<0.035:
			gas=0
			speed=0
			assisted=false
	jogging=false
	if not jog(dt,gas,turn): drive(dt,gas,turn,brake or auto_brake)
	if speed==0.: auto_brake=false
	tick(dt,engaged)
