extends SceneTree
const Shift=preload("res://shift.gd")
var failed=0
func check(ok,text):
	print("PASS " if ok else "FAIL ",text)
	if not ok: failed+=1
func _initialize():
	var s=Shift.new()
	s.straighten(0.0)
	s.tug=Vector2(0,12.07)
	s.heading=PI/4
	s.speed=0
	s.update(1./60,-1.,0.)
	check(s.collisions==1,"Rotated tug corner cannot cut through the lift")
	s=Shift.new()
	s.straighten(4.0)
	s.carts[0]=Vector2(0,12)
	s.tug=s.carts[0]+Vector2.from_angle(.19)*4
	s.heading=.19
	s.update(1./60,1.,0.)
	check(s.collisions==1,"Dolly corner counted even if center clears")
	s=Shift.new()
	var loaded=Shift.new()
	loaded.places=["cart","cart","cart","rack","rack","rack"]
	for i in 60:
		s.update(1./60,1.)
		loaded.update(1./60,1.)
	check(s.speed>loaded.speed,"Loaded train accelerates more slowly")
	s=Shift.new()
	check(not s.axis("lift",5.2),"Lift upper stop")
	s=Shift.new()
	check(not s.axis("bridge",5.2),"Bridge upper stop")
	s=Shift.new()
	s.job=3
	s.places=["cart","cart","cart","rack","rack","rack"]
	s.action()
	for f in 1200:
		s.update(1./60)
		if not s.assisted: break
	check(s.aligned(0,s.DEPOT) and s.collisions==0,"Loaded reverse to warehouse")
	s=Shift.new()
	s.job=3
	s.places=["cart","cart","cart","rack","rack","rack"]
	s.tug.y+=.12
	for i in 4: s.carts[i].y+=.12
	s.steering=.48
	var before=s.tug
	s.action()
	check(absf(s.steering-.48)<.001,"Assist preserves wheel angle on engagement")
	check(s.assisted and s.tug==before,"Assist acquires lane without instant jump")
	s.update(1./60)
	check(s.tug.distance_to(before)<.01,"Assist starts with smooth lateral motion")
	for f in 1200:
		s.update(1./60)
		if not s.assisted: break
	check(s.aligned(0,s.DEPOT) and s.collisions==0,"Corrected reverse reaches dock")
	s=Shift.new()
	s.speed=2.
	s.drive(1./60,1.,1.,false)
	check(absf(s.heading)>.0001 and absf(s.heading)<.002,"Steering input builds progressively")
	s=Shift.new()
	s.straighten(4.)
	s.tug.y=20.
	for i in 4: s.carts[i].y=20.
	var drift=0.
	for f in 170:
		s.drive(1./60,.6,.4 if f<110 else -.32,false)
		var lead=s.tug
		var angle=s.heading
		for i in 4:
			var offset=1.48 if i==0 else 1.67
			var pin=lead-Vector2.from_angle(angle)*offset
			var socket=s.carts[i]+Vector2.from_angle(s.angles[i])*(4.-offset)
			drift=maxf(drift,pin.distance_to(socket))
			lead=s.carts[i]
			angle=s.angles[i]
	print("Maximum pin drift ",drift," m")
	check(s.collisions==0 and drift<.00001,"Four rigid drawbars track rear pins in an S bend")
	s=Shift.new()
	s.straighten(4.)
	s.tug.y=20.
	for i in 4: s.carts[i].y=20.
	s.places=["cart","cart","cart","rack","rack","rack"]
	for f in 105:
		s.drive(1./60,-.24,.23 if f<18 else 0.,false)
	check(s.tug.x<3. and s.heading>.005 and s.collisions==0,"Small reverse steering correction at low speed")
	var angle=0.
	for f in 500:
		s.drive(1./60,-.43,1.,false)
		for i in 3: angle=maxf(angle,absf(angle_difference(s.angles[i],s.angles[i+1])))
		if s.contact: break
	print("Reverse contact at maximum dolly angle ",rad_to_deg(angle)," degrees")
	check(s.contact and s.penalties==30 and s.speed==0. and angle<.5,"Reverse jackknife stops before dolly overlap")
	s.recover()
	check(s.can_assist() and not s.contact,"Reverse clearance stop recoverable")
	quit(1 if failed else 0)
