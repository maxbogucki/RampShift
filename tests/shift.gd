extends SceneTree
const Shift=preload("res://shift.gd")
var failures=0
func check(condition):
	if not condition:
		failures+=1
		printerr("FAIL ",get_stack())
func _initialize():
	var s=Shift.new()
	check(not s.transfer(0,"bridge"))
	check(not s.valid_load())
	check(not s.axis("door",0))
	for n in 140:
		var step=s.plan()
		print(n," ",step," ",s.places)
		if s.finished: break
		s.action()
		for f in 1500:
			s.update(1.0/60)
			if s.busy=="" and not s.assisted: break
	check(s.finished)
	check(s.valid_load() and s.payload().x==6400)
	check(s.collisions==0)
	print("COMPLETE ",s.elapsed," s  ",s.score()," pts")
	s=Shift.new()
	for f in 180: s.update(1.0/60,1.0,0.4)
	check(s.collisions>0)
	s.recover()
	check(s.aligned(0,s.tug.x-4))
	print("PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
