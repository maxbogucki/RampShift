extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: errors+=1
func shot(name):
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png("res://evidence/sun-"+name+".png")
	return img
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.muted=true
	var w=game.world
	var camera=game.camera
	for k in [0,1,3,4,5]:
		game.start_flight(k)
		if k==3: game.command("sun")
		w.rain.visible=false # Isolate the sky from foreground drops.
		game.hud.clean=true
		var label=game.s.weather
		var light=w.sun.basis.z.normalized()
		var start=Vector3(-4.,20.,14.)
		camera.look_at_from_position(start,start+light)
		game.reflection.sync(camera,w,game.s,.6)
		var img=await shot(label)
		var center=img.get_size()/2
		var peak=0.
		var halo=0.
		for i in range(-3,4):
			for j in range(-3,4):
				peak=maxf(peak,img.get_pixelv(center+Vector2i(i,j)).get_luminance())
				halo+=img.get_pixelv(center+Vector2i(i+35,j)).get_luminance()/49.
		print(label," disc ",peak," sky ",halo)
		if k==5: check(peak<.35,"Storm obscures sky")
		elif k==3: check(peak<.9,"Daytime rain diffuses the sun")
		else: check(peak>halo+.06,"Light source aligns with shadow direction "+label)
		check(w.paint("d7edff+").emission_enabled==(k not in [1,3]),"Mast light state "+label)
		game.view=6
		game.update_camera(0.)
		await shot(label+"-apron")
	game.queue_free()
	await process_frame
	print("Horizon issues ",errors)
	quit(1 if errors else 0)
