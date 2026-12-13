extends SceneTree
var failures=0
const Shift=preload("res://shift.gd")
func check(value,name):
	print("PASS " if value else "FAIL ",name)
	if not value: failures+=1
func _initialize():
	var s=Shift.new()
	s.set_precision(true)
	check(s.manual_dock() and s.loader.x>.2,"Manual dock enabled")
	var origin=s.tug
	for i in 240: s.update(1./60,1.,0.)
	s.action()
	check(s.busy=="" and s.loader.y>=.139 and s.tug==origin,"Off-center approach stops short")
	for i in 76: s.update(1./60,0.,1.)
	for i in 45: s.update(1./60,1.,0.)
	check(absf(s.loader.x)<.035 and s.loader.y<.065,"Jog centers loader")
	s.action()
	for i in 120: s.update(1./60)
	check(s.loader==Vector2.ZERO and s.plan()[1]=="bridge","Dock reaches sill")
	s.job=6
	s.started=true
	s.places=["store","store","store","air","air","air"]
	s.action()
	check(s.busy=="" and s.manual_dock(),"Withdrawal requires reverse")
	for i in 180: s.update(1./60,-1.,0.)
	s.action()
	for i in 120: s.update(1./60)
	check(s.loader.y==1 and s.plan()[1]=="door","Withdrawn lock")
	s.action()
	for i in 240: s.update(1./60)
	check(s.finished,"Complete manual departure")
	s=Shift.new()
	s.set_precision(true)
	for i in 60: s.update(1./60,1.,0.)
	s.set_precision(false)
	s.action()
	for i in 130: s.update(1./60)
	check(s.loader==Vector2.ZERO,"Dock assist removes residual offset")
	s=Shift.new()
	s.toggle_operator()
	s.started=true
	s.straighten(-3.5)
	s.set_precision(true)
	check(not s.withdrawal_clear() and not s.blocked(s.tug,s.TUG_SIZE),"Legal parking within clearance zone")
	for i in 45: s.update(1./60,-.5,0.)
	check(s.tug.x< -3.86 and s.loader.y==1.,"Tug can back clear while precision selected")
	for i in 90: s.update(1./60,0.,0.,true)
	check(s.manual_dock() and s.speed==0.,"Docking takes over at full rest")
	s=Shift.new()
	s.set_precision(true)
	s.speed=.014
	s.steering=.48
	for i in 30: s.update(1./60)
	check(s.speed==0. and s.steering==0.,"Parking settles before loader takes input")
	print("Dock failures ",failures)
	quit(1 if failures else 0)
