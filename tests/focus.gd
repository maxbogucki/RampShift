extends SceneTree
var errors=0
var game
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func snap(label):
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/focus-"+label+".png")
func lose():
	game.hud.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.hud.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	for i in 20: game._process(.1)
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.muted=true
	var h=game.hud
	h.pause_on_focus_loss=true
	var s=game.s
	lose()
	game.command("action")
	game.command("action")
	game._process(.1)
	check(s.busy=="rollers","Untouched job starts normally")
	var before=[s.progress,s.elapsed,s.places.duplicate()]
	h.holds[0]="action"
	h.drag[4]=Vector2.ONE
	h.clean=true
	lose()
	await snap("cargo")
	check(before==[s.progress,s.elapsed,s.places] and s.busy=="rollers","Frozen rollers after focus returns")
	check(h.holds.is_empty() and h.drag.is_empty() and h.buttons.keys()==["continue_shift"],"Single resume over clean view")
	game.command("recover")
	game.command("reset")
	check(not h.confirm and s.penalties==0,"Modal ignores unrelated commands")
	game.command("action")
	game._process(.1)
	check(s.progress>before[0] and h.clean,"Resume guided transfer and preserve clean view")
	h.clean=false
	game.command("list")
	lose()
	game.command("list")
	check(not h.manifest,"Existing modal remains in control")
	game.command("training")
	game.command("drill2")
	game.command("action")
	game._process(.05)
	h.holds[1]="s"
	game._process(.15)
	var pos=game.s.tug
	check(game.s.speed<0.,"Drill in motion")
	root.size=Vector2i(390,844)
	lose()
	await snap("driving")
	check(game.s.tug==pos and h.buttons.has("continue_shift"),"Paused reverse in portrait")
	if h.buttons.has("continue_shift"):
		var tap=InputEventScreenTouch.new()
		tap.position=h.buttons.continue_shift.get_center()
		tap.pressed=true
		h._input(tap)
		tap.pressed=false
		h._input(tap)
	var speed=game.s.speed
	h.holds[2]="s"
	game._process(.1)
	check(game.s.speed>speed,"Held throttle blocked until neutral")
	h.holds.clear()
	game._process(.1)
	h.holds[2]="s"
	game._process(.1)
	check(game.s.speed<0 and game.s.tug!=pos,"Touch resume and rearm")
	game.command("cancel")
	check(game.s==s and not game.school.active,"Practice still returns to flight")
	for key in [JOY_BUTTON_A,JOY_BUTTON_B]:
		var clock=s.elapsed
		h.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		game._process(.1)
		h.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		check(h.interrupted and s.elapsed==clock,"OS pause requires explicit resume")
		var button=InputEventJoypadButton.new()
		button.button_index=key
		button.pressed=true
		h._input(button)
		game._process(.1)
		check(not h.interrupted and s.elapsed>clock,"Controller resumes "+str(key))
	game.queue_free()
	await process_frame
	print("Focus errors ",errors)
	quit(1 if errors else 0)
