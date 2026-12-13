extends SceneTree
const Shift=preload("res://shift.gd")
const Crew=preload("res://crew.gd")
var failures=0
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize():
	var s=Shift.new(1)
	var crew=Crew.new()
	crew.choose(Crew.DRIVER,s)
	s.started=true
	s.straighten(3.8)
	s.tug.y+=.2
	for i in 4: s.carts[i].y+=.2
	crew.choose(Crew.LOADER,s)
	for f in 320:
		var k=crew.controls(s,1./60,0,0,false,false)
		s.update(1./60,k[0],k[1],k[2],k[3])
	check(s.parked() and s.aligned(0,0.) and s.penalties==0,"Crew centers after offset handover")
	s=Shift.new(1)
	s.straighten(3.73)
	crew.choose(Crew.PAIR,s)
	crew.controls(s,.01,0.,0.,false,false)
	crew.handoff(s)
	s.speed=3.
	for f in 22:
		var k=crew.controls(s,1./60,1.,0.,false,false)
		s.update(1./60,k[0],k[1],k[2],k[3])
	check(crew.signed_off and crew.arrivals==0,"Overshoot keeps driver clearance")
	s=Shift.new()
	s.speed=2.
	s.action()
	s.update(.1)
	check(s.speed>1. and s.speed<1.5,"Action applies brake without instant stop")
	for i in 60: s.update(1./60)
	check(s.speed==0.,"Braking releases at rest")
	var file_name="user://unreadable-"+str(OS.get_process_id())+".json"
	var file=FileAccess.open(file_name,FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	var book=preload("res://career.gd").new()
	book.open(file_name)
	s=Shift.new()
	s.finished=true
	s.places=["store","store","store","air","air","air"]
	book.complete(s)
	check(FileAccess.get_file_as_string(file_name)=="broken","Broken roster preserved")
	DirAccess.remove_absolute(file_name)
	print("Handover failures ",failures)
	quit(1 if failures else 0)
