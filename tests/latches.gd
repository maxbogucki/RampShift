extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func shot(name):
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/latch-"+name+".png")
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.muted=true
	game.hud.clean=true
	var w=game.world
	var s=game.s
	check(not w.platform_stops.bridge.visible and not w.platform_stops.lift.visible,"No raised stops on empty loader at reset")
	check(w.platform_stops.has("air0") and not w.platform_stops.air0.get_parent() in w.units,"Restraints stay attached to equipment")
	game.start_flight(1)
	game.hud.clean=true
	s=game.s
	s.straighten(4.)
	w.sync(s,0.)
	game.camera.look_at_from_position(Vector3(-2.65,1.57,14.28),Vector3(-.53,1.1,12.75))
	game.reflection.sync(game.camera,w,s,1.)
	await shot("locked")
	check(w.platform_stops.size()==15,"Three bays, six rack decks, four dollies and two stages")
	check(w.platform_stops.has("cart0"),"Dolly 1 hardware present")
	if w.platform_stops.has("cart0"):
		var block=w.platform_stops.cart0
		check(block.visible and block.global_position.distance_to(s.point(3,"cart"))<.001,"Loaded cart pins up")
		var pos=block.global_position
		s.locks[3]=false
		w.sync(s,.045)
		check(block.visible and block.global_position.y<pos.y and block.global_position.y>pos.y-.14,"Pins travel through deck")
		await shot("moving")
		w.sync(s,.18)
		check(not block.visible,"Clear of roller plane")
		await shot("down")
		s.locks[3]=true
		w.sync(s,.15)
		check(block.visible and block.global_position.is_equal_approx(pos),"Re-latch")
		check(s.transfer(3,"lift")==false,"Transfer blocked under latch")
		s.locks[3]=false
		check(s.transfer(3,"lift"),"Released dolly transfer")
		for i in 80:
			s.update(.02)
			w.sync(s,.02)
		check(not block.visible and block.global_position.z==pos.z and w.units[3].global_position.z<pos.z-1.,"Hardware stays on dolly")
		game.start_flight(0)
		s=game.s
		var events=0
		var total=0
		for j in 110:
			if s.finished: break
			s.action()
			for n in 500:
				s.update(.05)
				if s.busy=="" and not s.assisted: break
			w.sync(s,.2)
			for i in 6:
				var pin=w.platform_stops[w.latch_key(s,i)]
				if pin.visible!=s.locks[i] or pin.visible and pin.global_position.distance_to(s.point(i,s.places[i]))>.003: events+=1
				total+=1
		check(events==0 and total>400 and s.finished,"All placements and lock states "+str(total)+" errors "+str(events))
	for flight in [1,2,5]:
		game.start_flight(flight)
		s=game.s
		var good=true
		for i in 6:
			var latch=w.platform_stops[w.latch_key(s,i)]
			if not latch.visible or latch.global_position.distance_to(s.point(i,s.places[i]))>.003: good=false
		check(good,"Loaded start "+str(flight))
	game.queue_free()
	await process_frame
	print("Latch errors ",errors)
	quit(1 if errors else 0)
