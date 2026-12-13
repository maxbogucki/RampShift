extends SceneTree
const Shift=preload("res://shift.gd")
var failures=0
func check(condition,description):
	if not condition:
		print("FAIL  ",description)
		failures+=1
	else: print("PASS  ",description)

func _initialize():
	var s=Shift.new()
	check(s.HIGH>=4.16 and s.HIGH<=4.47,"Cargo sill within 767-300F ground clearance E")
	s.job=6
	s.tug=Vector2(-5,12)
	s.carts[3]=Vector2(0,12)
	check(not s.axis("dock",1.0),"Withdrawal with dolly in swept area blocked")
	s=Shift.new()
	s.job=3
	s.places=["cart","cart","cart","rack","rack","rack"]
	s.action()
	var target=s.target
	s.axis("lift",s.LOW)
	check(s.assisted and s.target==target and s.busy=="","Drive assist cannot be retargeted by lift control")
	s=Shift.new()
	s.heading=.7
	s.speed=1.5
	for i in 120: s.update(1.0/60,1.,0.)
	check(s.collisions>0 or s.tug.y>13,"Manual steering moves train or stops on contact")
	s=Shift.new()
	s.elapsed=603
	s.job=6
	s.finished=true
	check(s.score()<900,"Overtime reduces score")
	s=Shift.new()
	s.places[0]="bridge"
	s.locks[0]=false
	check(not s.axis("bridge",3.55),"Bridge will not lower with free freight")
	s=Shift.new()
	s.locks[1]=false
	check(not s.transfer(1,"bridge"),"Nearer freight blocks deep extraction")
	s=Shift.new()
	s.places[0]="cart"
	s.locks[0]=false
	s.update(.01,1.0)
	check(s.speed==0,"Unsecured freight blocks travel")
	s=Shift.new()
	s.places[0]="lift"
	s.locks[0]=false
	check(not s.transfer(0,"cart"),"High lift blocks handoff to dolly")
	s=Shift.new()
	s.places[0]="lift"
	s.locks[0]=false
	s.lift=s.LOW
	s.carts[0].x=.25
	check(not s.transfer(0,"cart"),"Misaligned dolly blocks handoff")
	s=Shift.new()
	s.job=6
	s.places=["store","store","store","air","air","air"]
	s.loader.y=1
	s.tug.x=-8
	s.door=1
	s.locks[4]=false
	check(not s.axis("door",0),"Door refuses unlatched outbound load")
	s=Shift.new()
	check(s.blocked(Vector2(-31,26),s.TUG_SIZE),"Floodlight mast collision")
	check(s.blocked(Vector2(-2.5,6.5),s.TUG_SIZE),"Loader collision")
	check(s.blocked(Vector2(-26,16),s.TUG_SIZE),"Warehouse collision")
	check(s.blocked(Vector2(9,8),s.TUG_SIZE),"Engine collision")
	print(failures," failures")
	quit(1 if failures else 0)
