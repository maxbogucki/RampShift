extends SceneTree
var game
var failures=0
func _initialize(): call_deferred("run")
func check(value,label):
	print("PASS " if value else "FAIL ",label)
	if not value: failures+=1
func capture(label):
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+label+".png")
func key(k):
	var ev=InputEventKey.new()
	ev.pressed=true
	ev.keycode=k
	Input.parse_input_event(ev)
	await process_frame
	ev.pressed=false
	Input.parse_input_event(ev)
	await process_frame
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	await process_frame
	await key(KEY_P)
	await capture("plan")
	check(game.hud.planner and game.hud.buttons.has("action"),"Custom flight accessible")
	for i in 4: await key(KEY_DOWN)
	await key(KEY_RIGHT)
	await capture("plan-rejected")
	await key(KEY_E)
	check(game.hud.planner and not game.hud.buttons.has("action"),"Duplicate freight rejected")
	await key(KEY_LEFT)
	await key(KEY_UP)
	await key(KEY_RIGHT)
	await key(KEY_E)
	await capture("atlas")
	check(game.s.atlas and game.s.custom and game.world.aircraft[1].visible and not game.world.aircraft[0].visible,"Custom AT-44 appears")
	for item in game.world.wrapping:
		check(item[0].get_shader_parameter("kind")==game.s.packs[item[1]],"Cargo finish "+str(item[1]))
	await key(KEY_E)
	await key(KEY_E)
	for n in 35: await process_frame
	await capture("atlas-transfer")
	await key(KEY_P)
	check(game.dispatch.deadline==2 and game.dispatch.selected==3,"Planner retains last accepted configuration")
	await key(KEY_RIGHT)
	await key(KEY_UP)
	await key(KEY_LEFT)
	check(game.dispatch.stage==4,"Loader arrival offered")
	await key(KEY_LEFT)
	check(game.dispatch.time_label().begins_with("04:45") and game.dispatch.create_shift().LIMIT==285,"Gate sprint matches job")
	await capture("plan-sprint")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await key(KEY_BACKSPACE)
	await key(KEY_ENTER)
	check(game.s.atlas and game.s.LIMIT==300 and not game.s.started,"Restart keeps accepted plan after cancelled edit")
	game.queue_free()
	await process_frame
	print("Custom UI failures ",failures)
	quit(1 if failures else 0)
