extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: errors+=1
func shot(label):
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/phone-"+label+".png")
	var rects=game.hud.buttons
	var screen=Rect2(Vector2.ZERO,game.hud.size)
	for key in rects:
		if not screen.encloses(rects[key]): check(false,label+" out of range "+key)
		for other in rects:
			if key<other and rects[key].intersects(rects[other]): check(false,label+" overlap "+key+" "+other)
func tap(key):
	if not game.hud.buttons.has(key):
		check(false,"Missing "+key)
		return
	var event=InputEventScreenTouch.new()
	event.index=0
	event.position=root.get_final_transform()*game.hud.buttons[key].get_center()
	for pressed in [true,false]:
		event.pressed=pressed
		Input.parse_input_event(event)
		for i in 2: await process_frame
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	await shot("apron")
	check(game.hud.tall and game.hud.size.x<900,"Phone aspect")
	await tap("board")
	await shot("board")
	await tap("custom")
	await shot("custom")
	await tap("option2")
	await tap("action")
	check(game.s.custom and game.s.job==3,"Start exchange by touch")
	await tap("operator")
	await tap("menu")
	await shot("tools")
	await tap("guide")
	await shot("guide")
	check(game.hud.guide,"Guide reached")
	await tap("cancel")
	await tap("action")
	game.s.speed_limit=11.
	game.s.notice=0
	await shot("lane")
	check(game.hud.buttons.has("w") and game.hud.buttons.has("brake"),"Full driving pad")
	await tap("list")
	await shot("cargo")
	check(game.hud.manifest,"Manifest by touch")
	await tap("list")
	root.size=Vector2i(932,430)
	for i in 6: await process_frame
	await shot("rotated")
	check(not game.hud.tall and game.hud.size.x>=1280 and not game.hud.manifest,"Rotation returns to landscape")
	game.queue_free()
	await process_frame
	print("Portrait errors ",errors)
	quit(1 if errors else 0)
