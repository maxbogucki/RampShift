extends SceneTree
var game
var failures=0
func _initialize(): call_deferred("run")
func key(code,down):
	var e=InputEventKey.new()
	e.pressed=down
	e.keycode=code
	e.physical_keycode=code
	Input.parse_input_event(e)
	await process_frame
func hold(code,frames):
	await key(code,true)
	for i in frames-1: await process_frame
	await key(code,false)
func shot(name):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+name+".png")
func check(value,msg):
	print("PASS " if value else "FAIL ",msg)
	if not value: failures+=1
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	for i in 5: await process_frame
	await hold(KEY_J,1)
	check(game.s.manual_dock(),"J selects precision mode")
	await hold(KEY_W,42)
	await shot("manual-dock-limit")
	check(game.s.loader.y>=.139 and game.s.loader.x>.2,"Hold W hits offset stop")
	await hold(KEY_A,19)
	await hold(KEY_W,9)
	await shot("manual-dock-close")
	check(absf(game.s.loader.x)<.035 and game.s.loader.y<.065,"Keyboard approach")
	check(game.s.notice<=0 or not "Center with" in game.s.message,"Alignment clears obsolete warning")
	await hold(KEY_E,10)
	check(game.s.loader==Vector2.ZERO,"E locks dock")
	await shot("manual-dock-locked")
	game.queue_free()
	await process_frame
	print("Jog failures ",failures)
	quit(1 if failures else 0)
