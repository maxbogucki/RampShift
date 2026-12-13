extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	if game.reflection==null:
		print("FAIL requires a rendering device")
		quit(1)
		return
	for i in 20: await process_frame
	game.s.job=3
	game.s.places=["cart","cart","cart","rack","rack","rack"]
	game.s.action()
	var start=Time.get_ticks_usec()
	var times=[]
	var last=start
	var mirrors=0
	var peak=0.
	while last-start<2000000 or times.size()<30:
		var previous=game.reflection.last_state
		await process_frame
		if previous!=game.reflection.last_state: mirrors+=1
		var now=Time.get_ticks_usec()
		times.append((now-last)*.001)
		last=now
		peak=maxf(peak,Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var seconds=(last-start)*.000001
	times.sort()
	print("Reverse run ",seconds," s, median ",times[times.size() >> 1]," ms, p95 ",times[int(times.size()*.95)]," ms, mirror ",mirrors," frames, peak primitives ",peak)
	print("Train X ",game.s.tug.x," speed ",game.s.speed," contacts ",game.s.collisions)
	var passed=game.s.tug.x<3. and game.s.collisions==0 and mirrors>0 and mirrors<=ceil(seconds*21)+2 and peak<900000
	if not passed: print("FAIL reflection budget or drive")
	game.queue_free()
	await process_frame
	quit(0 if passed else 1)
