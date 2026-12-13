extends SceneTree
var errors=0
var game
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func frame(n):
	for i in n:
		game._process(1./30.)
		game.hud.queue_redraw()
		await process_frame
func key(code,down):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	await process_frame
func shot(label):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/rear-"+label+".png")
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.muted=true
	game.start_flight(2)
	game.command("sun")
	game.command("operator")
	game.command("camera")
	var s=game.s
	var h=game.hud
	await frame(6)
	check(h.buttons.has("rear") and game.mirrors.active,"Driver offers rear check")
	var ahead=-game.camera.global_basis.z
	await key(KEY_S,true)
	await key(KEY_Q,true)
	await frame(12)
	check(ahead.dot(-game.camera.global_basis.z)<-.88 and s.speed<0. and not game.mirrors.active,"Look back while reversing")
	await shot("loaded")
	check(not h.buttons.rear.intersects(preload("res://bend.gd").panel(h)),"Rear control clears the train diagram")
	await key(KEY_S,false)
	await key(KEY_SPACE,true)
	await frame(16)
	check(s.parked() and game.glance==1.,"Brake while turned")
	await key(KEY_SPACE,false)
	await key(KEY_Q,false)
	await frame(11)
	check(game.glance==0. and game.mirrors.active and ahead.dot(-game.camera.global_basis.z)>.998,"Return to forward sight line")
	root.size=Vector2i(390,844)
	await frame(8)
	await shot("drive-phone")
	var gauge=preload("res://lane.gd").panel(h)
	check(not gauge.grow(8.).intersects(h.buttons.rear),"Brake gauge clears portrait rear control")
	game.start_flight(0)
	game.command("camera")
	root.size=Vector2i(390,844)
	await frame(8)
	if not h.buttons.has("rear"):
		check(false,"Missing phone button")
	else:
		var point=h.buttons.rear
		for k in h.buttons:
			if k!="rear" and point.intersects(h.buttons[k]): check(false,"Overlaps "+k)
		var e=InputEventScreenTouch.new()
		e.index=2
		e.position=point.get_center()
		e.pressed=true
		h._input(e)
		await frame(12)
		check(game.glance==1.,"Touch looks back")
		await shot("phone")
		e.pressed=false
		h._input(e)
		await frame(11)
		check(game.glance==0.,"Release recenters view")
		e.pressed=true
		h._input(e)
		for i in game.views.size(): game.command("camera")
		await frame(12)
		check(game.glance==0. and not h.holds.has(2),"Cycling views releases a hidden rear button")
		e.pressed=false
		h._input(e)
	game.command("camera")
	await frame(5)
	check(not h.buttons.has("rear") and game.glance==0.,"No stale view")
	game.queue_free()
	for i in 5: await process_frame
	print("Rear errors ",errors)
	quit(1 if errors else 0)
