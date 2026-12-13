extends SceneTree
var game
var failures=0
func _initialize(): call_deferred("run")
func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failures+=1
func send(code,down):
	var event=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	await process_frame
func tap(code):
	await send(code,true)
	await send(code,false)
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	await process_frame
	await tap(KEY_R)
	check(game.s.penalties==0,"No recovery cost before shift")
	await tap(KEY_O)
	await send(KEY_E,true)
	for i in 5: await process_frame
	await send(KEY_E,false)
	await process_frame
	check(game.s.paused_actuator,"Hold to dock, release to pause")
	await tap(KEY_O)
	check(not game.s.paused_actuator and not game.s.operator,"Mode change resumes paused actuator")
	for i in 50: await process_frame
	await tap(KEY_O)
	await send(KEY_B,true)
	for i in 35: await process_frame
	await send(KEY_B,false)
	check(game.s.bridge==game.s.HIGH,"B holds bridge to sill")
	await send(KEY_L,true)
	for i in 105: await process_frame
	await send(KEY_L,false)
	check(game.s.lift==game.s.HIGH,"L holds lift to sill")
	await tap(KEY_BACKSPACE)
	check(game.hud.confirm,"Keyboard opens restart dialog")
	await tap(KEY_ESCAPE)
	check(not game.hud.confirm and game.s.started,"Escape cancels restart")
	await tap(KEY_BACKSPACE)
	await tap(KEY_ENTER)
	check(not game.s.started and game.s.operator and game.s.loader.y==1,"Enter restarts in operator mode")
	var s=game.s
	s.job=4
	s.collected=3
	s.places=["store","store","store","air","bridge","cart"]
	s.locks[4]=false
	s.loader.y=0.0
	s.bridge=s.HIGH
	await tap(KEY_1)
	check(s.confirmed_unit==-1 and "Wrong" in s.message,"Wrong bay rejected")
	await tap(KEY_3)
	check(s.confirmed_unit==-1 and "occupied" in s.message,"Occupied bay rejected")
	await tap(KEY_2)
	check(s.confirmed_unit==4,"Correct bay accepted")
	s.locks[5]=false
	s.notice=0
	await tap(KEY_R)
	check(s.notice>0 and s.penalties==0,"Unsecured dolly explains blocked recovery")
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
