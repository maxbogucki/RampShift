extends SceneTree
var errors=0
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func run():
	var w=preload("res://equipment.gd").new()
	root.add_child(w)
	# This swatch scene skips build(), which normally attaches these nodes.
	for item in [w.scatter,w.rain,w.departure,w.traffic]: w.add_child(item)
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=3.
	cam.position=Vector3(0,0,5)
	var light=DirectionalLight3D.new()
	root.add_child(light)
	var group=w.group(w)
	var paints=[w.WHITE,w.AMBER,w.ORANGE,w.INK,w.BLACK,w.DARK,w.TEAL,w.SILVER,w.STEEL]
	for i in paints.size():
		for row in 2:
			var pos=Vector3(.55*(i-4),.55-row*1.1,0)
			w.shape(w if row==0 else group,pos,Vector3(.48,.76,.25),paints[i])
	var lamp=w.shape(group,Vector3(-.275,-1.2,0),Vector3(.4,.23,.1),"ff3322+")
	var moving=w.shape(group,Vector3(.275,-1.2,0),Vector3(.4,.23,.1),w.AMBER)
	w.batch_rigid(group,[moving])
	check(is_instance_valid(moving) and is_instance_valid(lamp) and group.get_child_count()==4,"Two finishes batched independently of lamps and animated controls")
	for f in 6: await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png("res://evidence/finishes.png")
	var largest=0.
	for i in paints.size():
		var point=Vector2i(root.get_final_transform()*cam.unproject_position(Vector3(.55*(i-4),.55,0)))
		var a=img.get_pixelv(point)
		var b=img.get_pixel(point.x,img.get_height()-point.y)
		var delta=maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))
		largest=maxf(largest,delta)
		print(paints[i]," ",a.to_html()," ",b.to_html())
	print("Peak channel difference ",largest)
	check(largest<.013,"Colors match source swatches")
	w.queue_free()
	await process_frame
	print("Palette errors ",errors)
	quit(1 if errors else 0)
