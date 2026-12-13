extends RefCounted
# A prediction always runs on a separate train. Reuse the game's actual
# brakes, articulated drawbars and collision checks without affecting play.
const Shift=preload("res://shift.gd")
var sim=Shift.new()
var cooldown=0.
var key=[]
var cart=-1
var goal=Vector2.ZERO
var predicted=Vector2.ZERO
var angle=0.
var obstruction=false
var in_range=false
var visible=false

func update(s,task,dt):
	visible=s.operator and s.busy=="" and task[1]=="drive" and task.size()>3 and s.secured()
	if not visible:
		key=[]
		return
	cart=task[3]
	goal=Vector2(task[2]-4.*(cart+1),s.LANE)
	var next=[s,cart,goal]
	cooldown-=dt
	# At 4.5 m/s a cached prediction could skip the whole green zone.
	if key==next and cooldown>0. and absf(s.carts[cart].x-goal.x)>3. and not s.parked(): return
	key=next
	cooldown=.065
	obstruction=false
	predicted=s.carts[cart]
	angle=s.angles[cart]
	if not s.parked():
		sim.tug=s.tug
		sim.heading=s.heading
		sim.carts=s.carts.duplicate()
		sim.angles=s.angles.duplicate()
		sim.loader=s.loader
		sim.places=s.places.duplicate()
		sim.KG=s.KG.duplicate()
		sim.speed=s.speed
		sim.weather=s.weather
		sim.steering=s.steering
		sim.contact=false
		var frame=clampf(dt,1./240,.18)
		var tick=frame/maxi(1,ceili(frame*60))
		for i in ceili(1.2/tick):
			sim.drive(tick,0.,s.steering,true)
			if sim.speed==0.: break
		predicted=sim.carts[cart]
		angle=sim.angles[cart]
		obstruction=sim.contact
	in_range=not obstruction and predicted.distance_to(goal)<.13 and absf(angle)<.05

func side_warning():
	return absf(predicted.y-goal.y)>.09

func caption():
	if obstruction: return "D%d   /   CLEARANCE RISK"%(cart+1)
	if in_range: return "D%d   /   BRAKE NOW"%(cart+1)
	if absf(angle)>=.05: return "D%d   /   YAW %+.1f°"%[cart+1,rad_to_deg(angle)]
	if side_warning(): return "D%d   /   SIDE %+.2f m"%[cart+1,predicted.y-goal.y]
	return "D%d   /   BRAKE POINT"%(cart+1)
