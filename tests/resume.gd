extends SceneTree
const Checkpoint=preload("res://checkpoint.gd")
const Shift=preload("res://shift.gd")
const Crew=preload("res://crew.gd")
var failures=0
func check(ok,text):
	if not ok:
		print("FAIL ",text)
		failures+=1
func _initialize():
	var path="user://test-save-"+str(OS.get_process_id())+".json"
	var slot=Checkpoint.new()
	var count=0
	for flight in 6:
		var s=Shift.new(flight)
		slot.open(path,flight)
		var n=0
		for step in 115:
			if s.finished: break
			var old=s.job+s.collected
			s.action()
			for frame in 1600:
				if s.busy=="" and not s.assisted: break
				s.update(1./60)
			if old==s.job+s.collected: continue
			slot.capture(s,Crew.SOLO)
			var fresh=Checkpoint.new()
			fresh.open(path,flight)
			var next=fresh.restore(Crew.new())
			if next==null:
				print("FAIL no saved pallet ",flight," ",old)
				quit(1)
				return
			check(next.places==s.places and next.locks==s.locks and next.plan()==s.plan(),"Manifest or next move changed")
			check(absf(next.elapsed-s.elapsed)<.001 and next.score()==s.score(),"Time and score retained")
			check(next.loader==s.loader and next.bridge==s.bridge and next.lift==s.lift,"Platform heights")
			s=next
			n+=1
			count+=1
		print("Flight ",flight," restored ",n," dispatch ",s.finished)
		check(s.finished and s.valid_load() and n==9-3*Career.FLIGHTS[flight].phase,"Resume to dispatch")
		slot.clear_flight(s)
		check(not FileAccess.file_exists(path),"Remove completed flight")
	var bad=FileAccess.open(path,FileAccess.WRITE)
	bad.store_string("[0,12,1,2,3,0,0,0]")
	bad.close()
	slot.open(path,5)
	check(slot.data.is_empty() and slot.read_only,"Corrupt checkpoint preserved")
	check(not slot.valid([4,8,12,0,0,0,0,0],1),"Reject locked flight")
	check(not slot.valid([1,1,12,0,0,0,0,0],5),"Reject impossible milestone")
	check(not slot.valid([0,1,12,0,0,0,1,1],5),"Reject impossible crew")
	var orphan=FileAccess.open(path,FileAccess.WRITE)
	orphan.store_string("[4,8,120000,0,0,1,0,1]")
	orphan.close()
	slot.open(path,0)
	check(slot.data.is_empty() and not slot.read_only and slot.saved,"Preserve inaccessible flight without blocking new saves")
	var active=Shift.new()
	active.job=1
	active.places[0]="cart"
	slot.capture(active,Crew.SOLO)
	var later=Checkpoint.new()
	later.open(path,0)
	check(not later.data.is_empty() and later.data[0]==0,"Can write and restore early flight")
	check(FileAccess.file_exists(path+".unavailable") and FileAccess.get_file_as_string(path+".unavailable")=="[4,8,120000,0,0,1,0,1]","Detached flight kept unchanged")
	DirAccess.remove_absolute(path+".unavailable")
	DirAccess.remove_absolute(path)
	print("Restores ",count," failures ",failures)
	quit(1 if failures else 0)
const Career=preload("res://career.gd")
