extends SceneTree
var issues=0
var game
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: issues+=1
func shot(key):
	var h=game.hud
	for i in 5:
		h.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/manifest-"+key+".png")
	for k in h.buttons:
		if not Rect2(Vector2.ZERO,h.size).encloses(h.buttons[k]): check(false,"Offscreen "+k)
		for other in h.buttons:
			if k<other and h.buttons[k].intersects(h.buttons[other]): check(false,"Overlap "+k+" / "+other)
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.set_process(false)
	var h=game.hud
	var sheet=h.sheet
	var s=game.s
	game.command("action")
	game.command("action")
	game._process(.11)
	game.command("list")
	await shot("moving")
	check(h.buttons.size()==7 and sheet.selected==0 and sheet.route(s,0)=="Bay A to Bridge","Focus and origin in transit")
	var time=s.elapsed
	var before=s.payload()
	check(sheet.occupancy(s)==[0,1,2] and before.x==6690 and s.payload(true).is_equal_approx(Vector2(6400,.24375)),"Current vs departure")
	game.command("previous")
	check(sheet.selected==5,"Arrow wraps to last freight")
	var ev=InputEventJoypadButton.new()
	ev.pressed=true
	ev.button_index=JOY_BUTTON_DPAD_DOWN
	h._input(ev)
	check(sheet.selected==0 and s.penalties==0,"D-pad inspects without recovery")
	root.size=Vector2i(390,844)
	await shot("phone")
	for pressed in [true,false]:
		var tap=InputEventScreenTouch.new()
		tap.index=0
		tap.pressed=pressed
		tap.position=h.buttons.unit4.get_center()
		h._input(tap)
	game._process(.16)
	check(sheet.selected==4 and s.elapsed==time and s.payload()==before and h.manifest and s.moving==0,"Tap changes inspection only")
	await shot("select")
	game.command("cancel")
	game._process(.15)
	check(s.elapsed>time and not h.manifest,"Transfer continues")
	root.size=Vector2i(1120,630)
	for i in 6:
		var data=preload("res://shift.gd").new(i)
		var end=data.payload(true)
		data.places=["store","store","store","air","air","air"]
		check(data.payload().is_equal_approx(end) and sheet.occupancy(data)==[5,4,3],"Departure "+str(i))
	var plan=preload("res://dispatch.gd").new()
	var custom=plan.create_shift()
	check(sheet.route(custom,5)=="Rack 3 to Bay A" and sheet.route(custom,1)=="Bay B to Store 2","Browser routes without fallback glyphs")
	game.start_flight(1)
	game.command("list")
	await shot("empty")
	check(sheet.occupancy(game.s)==[-1,-1,-1] and game.s.payload()==Vector2.ZERO,"Loaded train means empty hold")
	game.queue_free()
	await process_frame
	print("Load sheet errors ",issues)
	quit(1 if issues else 0)
