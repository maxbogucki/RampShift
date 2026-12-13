extends SceneTree
const Shift=preload("res://shift.gd")

# Simulate the variable frame cadence of a smaller browser, including an
# occasional slow frame. Each frame gets the same physics substeps as ramp.gd.
func _initialize():
	var random=RandomNumberGenerator.new()
	random.seed=763
	for run in 8:
		var s=Shift.new()
		var steps=0
		while not s.finished and steps<90:
			s.action()
			steps+=1
			for f in 2000:
				var dt=1.0/[12.,20.,24.,30.,50.,60.,90.,120.][run]
				if random.randf()<.05: dt=random.randf_range(.07,.18)
				var count=maxi(1,ceili(dt*60))
				for j in count: s.update(dt/count)
				if s.busy=="" and not s.assisted: break
		print("Cadence ",run," actions ",steps," contacts ",s.collisions," elapsed ",s.elapsed)
		if not s.finished or not s.valid_load() or s.collisions!=0 or steps!=79:
			print("FAIL ",s.plan()," ",s.tug," ",s.places)
			quit(1)
			return
	print("PASS 8 frame cadences")
	quit()
