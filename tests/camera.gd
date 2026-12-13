extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	var s=game.s
	var errors={}
	s.job=3
	s.started=true
	s.places=["cart","cart","cart","rack","rack","rack"]
	s.straighten(12.)
	var shed=AABB(Vector3(-45,0,18),Vector3(24,8,10))
	var roof=AABB(Vector3(-45,6.35,13.73),Vector3(24,.36,4.55))
	for trip in 2:
		if trip:
			s.collected=3
			s.places=["store","store","store","cart","cart","cart"]
		for tick in 35:
			game.update_camera(.05)
			for obstacle in [shed,roof]:
				if obstacle.intersects_segment(game.last_eye,game.last_focus)!=null:
					errors["parked"+str(trip)]=game.last_eye
		s.action()
		for tick in 1200:
			s.update(1./60)
			game.world.tug.position=s.xyz(s.tug,0)
			game.update_camera(1./60)
			for obstacle in [shed,roof]:
				if obstacle.intersects_segment(game.last_eye,game.last_focus)!=null:
					errors["drive"+str(trip)]=game.last_eye
			if not s.assisted: break
	print("Warehouse camera obstructions ",errors)
	game.queue_free()
	await process_frame
	quit(0 if errors.is_empty() else 1)
