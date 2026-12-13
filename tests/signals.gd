extends SceneTree
var game
var issues=0
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: issues+=1
func shot(label,at,eye):
	var w=game.world
	game.camera.look_at_from_position(eye,at)
	w.update_detail(eye)
	game.reflection.sync(game.camera,w,game.s,.5)
	for f in 5: await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png("res://evidence/tug-"+label+".png")
	return img
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.set_process(false)
	game.hud.clean=true
	var s=game.s
	var w=game.world
	s.straighten(-13.)
	s.started=true
	s.elapsed=.044
	s.speed=-1.
	w.sync(s,0.)
	var p=w.tug.position
	var front=p+Vector3(4.6,2.68,1.04)
	var focus=p+Vector3(0,1.18,0)
	var bright=await shot("on",focus,front)
	var peak=w.signals.last_glare
	s.elapsed+=.6
	w.sync(s,0.)
	var dark=await shot("off",focus,front)
	var changed=0
	var centre=root.get_final_transform()*game.camera.unproject_position(w.signals.beacon.global_position)
	for x in range(maxi(0,int(centre.x)-27),mini(bright.get_width(),int(centre.x)+28)):
		for y in range(maxi(0,int(centre.y)-25),mini(bright.get_height(),int(centre.y)+26)):
			if bright.get_pixel(x,y).r>dark.get_pixel(x,y).r+.06: changed+=1
	print("Glare ",peak," to ",w.signals.last_glare,", changed ",changed)
	check(peak>.7 and w.signals.last_glare<.01 and changed>15 and w.signals.beacon.visible,"Reflector sweeps behind solid lens")
	var back=p+Vector3(-2.58,1.65,1.58)
	var target=p+Vector3(-1.5,.74,0)
	var reverse=await shot("reverse",target,back)
	check(w.ground.get_shader_parameter("tail_status").is_equal_approx(Vector2(.19,1)),"Reverse lights")
	w.sync(s,0.,0.,true)
	var brake=await shot("brake",target,back)
	var red=0
	for x in range(0,brake.get_width(),2):
		for y in range(0,brake.get_height(),2):
			var pixel=brake.get_pixel(x,y)
			if pixel.r>reverse.get_pixel(x,y).r+.14 and pixel.r>pixel.g*1.8: red+=1
	print("Brake pixels ",red)
	check(red>60 and w.ground.get_shader_parameter("tail_status")==Vector2.ONE,"Stop and reverse illuminate together")
	s.speed=1.
	w.sync(s,0.)
	check(w.ground.get_shader_parameter("tail_status").y==0.,"Moving forward clears reverse")
	w.set_day(true)
	await shot("day",focus,p+Vector3(3.75,2.2,2.45))
	check(not w.signals.flare.visible and w.signals.beacon.visible,"Daylight casing")
	game.queue_free()
	await process_frame
	print("Signal errors ",issues)
	quit(1 if issues else 0)
