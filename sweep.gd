extends RefCounted

# Forecast forward throttle with the wheel released. Two isolated courses
# use the same gate, cart and hitch checks as the live drive.
var ghost
var first=preload("res://diversion.gd").new()
var second=preload("res://course.gd").new()
var body=-1
var side=0
var gate=0
var seconds=0.
var cooldown=0.
var points=PackedVector2Array()
var forecast_count=0

func clear():
	body=-1
	cooldown=0.
	points.clear()

func update(f,s,dt,gas,brake,boost):
	var r=f.relay
	if r.chain.diversion.route!=2 or r.waiting or r.stopped() or s.tug.x>24. or gas<=0. or brake or s.speed<=0.:
		clear()
		return
	cooldown-=dt
	if cooldown>0.: return
	cooldown=.084
	predict(f,s,gas,boost)

func predict(f,s,gas,boost):
	var r=f.relay
	var b=r.chain.diversion
	if not ghost: ghost=f.FreightShift.new()
	ghost.tug=s.tug
	ghost.heading=s.heading
	ghost.steering=s.steering
	ghost.speed=s.speed
	ghost.loader=s.loader
	ghost.weather=s.weather
	ghost.contact=false
	ghost.carts=s.carts.duplicate()
	ghost.angles=s.angles.duplicate()
	ghost.places=s.places.duplicate()
	ghost.KG=s.KG.duplicate()
	first.gates=b.gates.duplicate()
	first.width=b.width
	first.cleared=b.cleared.duplicate()
	second.gates=r.gates.duplicate()
	second.width=r.width
	second.cleared=r.cleared.duplicate()
	for course in [first,second]:
		course.reason=""
		course.hit_body=-1
	forecast_count+=1
	body=-1
	points.clear()
	var trail=[]
	var step=1./30.
	for j in 135:
		ghost.drive(step,gas*(1.6 if boost else 1.),clampf(ghost.heading*.30,-.49,.49),false)
		if ghost.contact: return
		if j%8==0: trail.append([ghost.tug]+ghost.carts)
		first.check_train(ghost)
		if not ghost.contact: second.check_train(ghost)
		if ghost.contact:
			var hit=first if first.reason!="" else second
			body=hit.hit_body
			if body<0: return
			gate=1 if hit==first else 2
			side=hit.hit_side
			seconds=(j+1)*step
			var origin=s.tug if body==0 else s.carts[body-1]
			var target=ghost.tug if body==0 else ghost.carts[body-1]
			points.append(origin)
			for sample in trail: points.append(sample[body])
			points.append(target)
			return
		if ghost.carts.back().x>19.5: return

func vehicle():
	return "Tug" if body==0 else "Dolly "+str(body)

func instruction():
	if seconds<.75 or (body>0 and seconds<.55*body): return "Brake now"
	return "Aim right" if side<0 else "Aim left"

func draw(h,origin,scale_m):
	if body<0: return
	var a=origin+points[0]*scale_m
	var b=origin+points[-1]*scale_m
	var warn=Color("ff865d")
	for p in points: h.draw_circle(origin+p*scale_m,1.75,warn)
	h.draw_arc(a,12.,0,TAU,24,warn,2.,true)
	h.draw_circle(b,5.,warn)
