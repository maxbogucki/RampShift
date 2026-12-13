extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	for i in 60: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/profile.png")
	print("Initial view meshes ",game.world.find_children("*","MeshInstance3D",true,false).size())
	var draws=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("Draw calls ",draws)
	var primitives=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	print("Primitives ",primitives)
	print("Objects ",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	print("Texture memory ",Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
	game.queue_free()
	await process_frame
	quit(0 if draws>0 and draws<1100 and primitives>0 and primitives<450000 else 1)
