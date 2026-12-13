extends SceneTree
const Shift=preload("res://shift.gd")
const Aim=preload("res://aim.gd")
var failed=0
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failed+=1
func _initialize():
	var aim=Aim.new()
	var s=Shift.new(1)
	s.toggle_operator()
	s.straighten(4.)
	s.angles[0]=.08
	s.carts[0]=s.tug-Vector2.RIGHT*1.48-Vector2.from_angle(.08)*2.52
	for i in range(1,4): s.carts[i]=s.carts[i-1]-Vector2.RIGHT*4.
	aim.update(s,s.plan(true),0.)
	check(aim.visible and aim.cart==0 and not aim.in_range and "YAW" in aim.caption(),"Centered tug cannot hide dolly error")
	s.straighten(1.2)
	s.speed=4.5
	aim.update(s,s.plan(true),1./60)
	var before=aim.predicted
	s.drive(1./60,1.,0.,false)
	aim.update(s,s.plan(true),1./60)
	check(aim.predicted.x-before.x>.07,"Continuous near-field updates at top speed")
	for hz in [15.,30.,59.,60.,90.,120.,144.,240.]:
		s.straighten(2.45)
		s.speed=4.5
		aim.update(s,s.plan(true),1./hz)
		var dt=1./hz/ceilf(60./hz)
		for i in ceili(1.2/dt): s.drive(dt,0.,0.,true)
		check(aim.predicted.distance_to(s.carts[0])<.001,"Braking cadence "+str(hz))
	s.straighten(4.)
	s.angles[0]=.0504
	s.carts[0]=s.tug-Vector2.RIGHT*1.48-Vector2.from_angle(.0504)*2.52
	var game={"s":s,"crew":preload("res://crew.gd").new()}
	var hint=preload("res://guide.gd").new().instruction(game)
	check("straighten" in hint,"Pause hint covers yaw before lateral threshold")
	var cases=0
	var contacts=0
	var worst=0.
	for flight in [1,2,3,4,5]:
		for k in [-1.,1.]:
			for turn in [-.65,0.,.43]:
				s=Shift.new(flight)
				s.operator=true
				s.job=3
				s.collected=3 if k>0 else 0
				s.places=["store","store","store","cart","cart","cart"] if k>0 else ["cart","cart","cart","rack","rack","rack"]
				s.straighten(2. if k>0 else -20.)
				s.loader=Vector2.ZERO
				s.speed=k*4.4
				s.steering=turn
				var pose=[s.tug,s.carts.duplicate(),s.heading,s.angles.duplicate(),s.speed,s.collisions,s.penalties,s.contact]
				aim.update(s,s.plan(true),1./60)
				if not aim.visible or pose!=[s.tug,s.carts,s.heading,s.angles,s.speed,s.collisions,s.penalties,s.contact]:
					check(false,"Prediction mutated live pose or inactive")
					continue
				for i in 90:
					s.drive(1./60,0.,turn,true)
					if s.speed==0: break
				worst=maxf(worst,s.carts[aim.cart].distance_to(aim.predicted))
				if s.contact: contacts+=1
				if s.contact!=aim.obstruction or aim.in_range!=(not s.contact and s.aligned(aim.cart,aim.goal.x)):
					check(false,"Unexpected clearance forecast")
				cases+=1
	print("Predicted ",cases," contacts ",contacts," maximum error ",worst)
	check(cases==30 and worst<.001 and contacts>0,"Braking follows the loaded articulated train")
	s=Shift.new(2)
	s.operator=true
	s.collected=2
	s.places=["store","store","cart","cart","cart","rack"]
	aim.update(s,s.plan(true),0.)
	check(aim.cart==2 and aim.goal==Vector2(s.DEPOT-8.,s.LANE),"Third shed slot")
	s.operator=false
	aim.update(s,s.plan(true),0.)
	check(not aim.visible and aim.key.is_empty(),"No stale marker in Guided")
	print("Forecast errors ",failed)
	quit(1 if failed else 0)
