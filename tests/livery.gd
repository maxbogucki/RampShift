extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func shot(name,eye,target,side):
	game.camera.look_at_from_position(eye,target)
	game.reflection.sync(game.camera,game.world,game.s,1.)
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var frame=root.get_texture().get_image()
	frame.save_png("res://evidence/livery-"+name+".png")
	if name.begins_with("cowl"):
		var rows=0
		for y in range(181,242):
			var count=0
			for x in range(360,565):
				var c=frame.get_pixel(x,y)
				if (c.g>c.r+.14 if game.s.atlas else c.r>c.g+.14): count+=1
			if count>4: rows+=1
		print(name," painted rows ",rows)
		if rows<58: errors+=1
		return
	if side==0: return
	var white=0
	var color=0
	for x in range(395,535):
		for y in range(130,243):
			var c=frame.get_pixel(x,y)
			if y<172 and abs(x-465)<38 and c.r>.32 and c.g>.34 and c.b>.36: white+=1
			# The far side is in shadow. Detect the paint by hue.
			var colored=c.g>c.r+.076 and c.g>c.b-.025 if game.s.atlas else c.r>c.g+.12
			if colored and y>184: color+=1
	print(name," bright ",white," paint ",color)
	if white<100 or color<300: errors+=1
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.set_process(false)
	for i in [0,2]:
		game.start_flight(i)
		game.hud.clean=true
		game.world.set_day(true)
		var x=32. if i==2 else 38.8
		for sign_z in [-1.,1.]:
			await shot(str(i)+"-"+str(int(sign_z)),Vector3(x-2.,11.,sign_z*10.),Vector3(x,11.9,0.),sign_z)
		var height=4.65 if i==2 else 2.32
		await shot("cowl"+str(i),Vector3(7.77,height,11.1),Vector3(7.77,height,9.4),0)
		await shot("side"+str(i),Vector3(9.,9.,33.),Vector3(13.,6.,0.),0)
		game.world.set_day(false)
		await shot("night"+str(i),Vector3(-12.4,8.01,21.1),Vector3(0,3.31,5.5),0)
	game.queue_free()
	await process_frame
	print("Livery errors ",errors)
	quit(1 if errors else 0)
