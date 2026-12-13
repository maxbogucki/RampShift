extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func sample(label):
	for i in 15: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/graphics-"+label+".png")
	var calls=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var primitives=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	print(label," calls ",calls," primitives ",primitives)
	return primitives
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.start_flight(5)
	var full=await sample("full")
	game.command("menu")
	game.command("graphics")
	var eco=await sample("eco")
	check(eco<full and eco>1000 and game.reflection.last_state.is_empty(),"Eco reduces geometry and suspends ground render")
	check(game.world.rain.multimesh.visible_instance_count==2100 and Engine.max_fps==30,"Storm density reduced")
	game.start_flight(3)
	check(game.world.rain.multimesh.visible_instance_count==1200 and game.economy,"Profile follows flight change")
	check(not game.world.sun.shadow_enabled,"Flight change respects Eco shadows")
	game.command("sun")
	check(not game.world.sun.shadow_enabled,"Day switch respects Eco shadows")
	game.view=1
	for i in 10: await process_frame
	check(game.mirrors.redraws>0,"Safety mirrors stay active in Eco")
	game.command("graphics")
	game.view=0
	game.update_camera(0)
	await sample("restored")
	check(game.world.rain.multimesh.visible_instance_count==2400 and not game.economy and Engine.max_fps==60 and game.world.sun.shadow_enabled and not game.reflection.last_state.is_empty(),"Full mode restores effects")
	game.start_flight(5)
	game.command("graphics")
	game.command("graphics")
	check(not game.world.sun.shadow_enabled,"Full graphics preserves overcast sky")
	game.queue_free()
	await process_frame
	print("Graphics errors ",errors)
	quit(1 if errors else 0)
