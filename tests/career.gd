extends SceneTree
const Career=preload("res://career.gd")
const Shift=preload("res://shift.gd")
var failures=0
func check(condition,msg):
	if not condition:
		print("FAIL ",msg)
		failures+=1
func _initialize():
	var book=Career.new()
	var path="user://test-"+str(OS.get_process_id())+".json"
	book.open(path)
	for i in Career.FLIGHTS.size():
		check(book.unlocked()==i,"Unlock order")
		for manual in [false,true]:
			var s=Shift.new(i)
			if manual: s.toggle_operator()
			var legs=0
			for j in 110:
				if s.finished: break
				var task=s.plan()
				if task[1]=="bay":
					check(s.confirm_bay(s.BAYS[s.job]),"Assigned bay")
					continue
				s.action()
				if task[1]=="drive" and manual:
					legs+=1
					for f in 3000:
						var gap=task[2]-s.tug.x
						var slow=absf(gap)<5.5
						var throttle=signf(gap)*(.15 if slow else 1.)
						var brake=absf(gap)<.07
						s.update(1./60,0 if brake else throttle,0,brake,false)
						if brake and s.speed==0: break
				else:
					for f in 3000:
						s.update(1./60)
						if s.busy=="" and not s.assisted: break
			print(i," manual ",manual," time ",s.elapsed," score ",s.score()," penalties ",s.penalties," status ",s.plan())
			check(s.finished and s.valid_load() and s.collisions==0,"Flight "+str(i))
			if not manual:
				check(s.penalties==0 and book.grade(s)==3,"Clean guided run")
			elif s.speed_limit>0:
				check(s.penalties>=25,"Loaded speed penalty")
			book.complete(s)
			check(book.saved,"Save")
		var copy=Career.new()
		copy.open(path)
		check(copy.records==book.records and copy.stars()==3*(i+1),"Read back stars")
	DirAccess.remove_absolute(path)
	print("Career failures ",failures)
	quit(1 if failures else 0)
