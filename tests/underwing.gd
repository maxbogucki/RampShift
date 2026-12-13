extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.command("training")
	game.command("drill4")
	game.command("action")
	var issues=0
	for size in [Vector2i(932,430),Vector2i(390,844)]:
		root.size=size
		await process_frame
		for zoom in [.55,1.,2.]:
			game.zoom=zoom
			game.school.course.start(game.s)
			for n in range(-21,38):
				var s=game.s
				s.straighten(float(n))
				s.tug.y=game.school.course.path(float(n))
				for i in 4: s.carts[i].y=game.school.course.path(s.carts[i].x)
				game.school.course.check_train(s)
				game.school.course.show(game.world)
				game.hud.queue_redraw()
				game.world.sync(s,0.)
				game.update_camera(0.)
				var eye=game.camera.global_position
				var roof=game.world.tug.position+Vector3.UP*2.1
				# The loaded path is at z=12..18. Keep the sightline under
				# the lowest part of the wing in the entire crossing region.
				for j in 25:
					var point=eye.lerp(roof,j/24.)
					if point.x>11. and point.x<23. and point.y>=3.83:
						issues+=1
						break
				if game.camera.is_position_behind(roof): issues+=1
				if zoom==1. and n in [11,17,22,28,34]:
					for i in 3: await process_frame
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("res://evidence/underwing-%d-%d.png"%[size.x,n])
			if game.school.course.reason!="" or game.school.course.cleared.min()!=3: issues+=1
	print("Underwing issues ",issues)
	game.queue_free()
	await process_frame
	quit(0 if issues==0 else 1)
