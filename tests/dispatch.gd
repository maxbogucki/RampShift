extends SceneTree
var failures=0
func check(value,msg):
	if not value:
		print("FAIL ",msg)
		failures+=1
func _initialize():
	var p=preload("res://dispatch.gd").new()
	var book=preload("res://career.gd").new()
	var accepted=0
	for i in 8:
		for j in 8:
			for k in 8:
				p.choice=[i,j,k]
				var a=p.OPTIONS[k][2]
				var b=p.OPTIONS[j][2]
				var c=p.OPTIONS[i][2]
				var allowed=i!=j and j!=k and i!=k and max(a,b,c)<=3000 and a+b+c<=7200 and absf(c-a)*2.6/(a+b+c)<=.4
				var s=p.create_shift()
				check(allowed==(s!=null),"Eligibility "+str(p.choice))
				if not allowed: continue
				accepted+=1
				s.places=["store","store","store","air","air","air"]
				check(s.valid_load() and s.payload().is_equal_approx(p.load_vector()),"Projected vs actual payload")
				s.finished=true
				book.complete(s)
	check(book.records.is_empty(),"Unranked jobs must not unlock flights")
	print("Plans accepted ",accepted," of 512")
	p.choice=[1,6,2]
	p.deadline=3
	for stage in p.START.size():
		p.stage=stage
		p.weather=5
		var s=p.create_shift()
		var moves=0
		for j in 110:
			if s.finished: break
			moves+=1
			s.action()
			for i in 2500:
				s.update(1./60)
				if s.busy=="" and not s.assisted: break
		var benchmark=ceili(s.elapsed+moves*.6)
		print("Custom start ",stage," at 0.6s per action ",benchmark," s, limit ",s.LIMIT)
		check(benchmark<=s.LIMIT,"Shortest deadline includes input time "+str(stage))
		check(s.finished and s.valid_load() and s.penalties==0,"Complete custom job "+str(stage))
	print("Planner failures ",failures)
	quit(1 if failures else 0)
