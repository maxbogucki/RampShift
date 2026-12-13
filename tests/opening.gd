extends SceneTree
var game
var failures=0
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func frame(label):
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/intro-"+label+".png")
	var rects=game.hud.buttons
	for key in rects:
		for other in rects:
			if key<other and rects[key].intersects(rects[other]): check(false,label+" overlap "+key+" "+other)
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	await frame("landscape")
	var hud=game.hud
	var center=hud.size.x*.5
	var hatch=Rect2(center-150,133,300,200)
	check(not hud.buttons.board.intersects(hatch) and not hud.buttons.crew.intersects(hatch),"Clear view of cargo door")
	game.command("menu")
	await frame("menu")
	game.command("menu")
	game.command("operator")
	await frame("operator")
	game.command("operator")
	root.size=Vector2i(390,844)
	await frame("portrait")
	check(hud.buttons.has("board") and hud.buttons.has("crew") and hud.buttons.has("operator"),"Phone quick controls")
	game.command("crew")
	await frame("partner")
	game.command("menu")
	await frame("tools")
	game.queue_free()
	await process_frame
	print("Opening errors ",failures)
	quit(1 if failures else 0)
