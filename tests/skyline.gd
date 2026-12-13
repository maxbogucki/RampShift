extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: errors+=1
func shot(name):
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png("res://evidence/skyline-"+name+".png")
	return img
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.hud.clean=true
	game.view=6
	game.update_camera(0.)
	var jet=game.world.departure
	game.set_process(false)
	jet.seconds=5.72
	jet.advance(0.,false)
	var start=jet.position
	var night=await shot("night")
	jet.visible=false
	var reference=await shot("reference")
	var changed=0
	for x in night.get_width():
		for y in range(0,night.get_height()/3):
			if absf(night.get_pixel(x,y).r-reference.get_pixel(x,y).r)>.035: changed+=1
	print("Visible departure samples ",changed)
	check(changed>50,"Departure visible over the terminal")
	game.command("sun")
	jet.advance(.5,true)
	check(absf(start.x-jet.position.x-35.5)<.01 and jet.position.y>start.y and not jet.beacon.visible,"Climb and day lighting")
	await shot("day")
	game.command("guide")
	var paused=jet.position
	game._process(.1)
	check(paused==jet.position,"Guide stops background traffic")
	jet.advance(20.,true)
	check(not jet.visible,"Aircraft leaves scene")
	jet.advance(jet.INTERVAL-20.5,true)
	check(jet.visible and jet.position.distance_to(start)<.001,"Flight path repeats beyond stand")
	game.queue_free()
	await process_frame
	print("Skyline errors ",errors)
	quit(1 if errors else 0)
