extends SceneTree
var errors=0
func _initialize(): call_deferred("run")
func run():
	var g=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	g.command("bridge")
	g.command("camera")
	var s=g.s
	var f=g.freight
	var previous=Vector3.ZERO
	var peak=0.
	for frame in 310:
		if frame==90:
			s.lift=s.bridge
			s.straighten(4.)
			f.start_rollers(s,"lift")
		elif frame==175:
			s.progress=1.
			s.tick(0.)
			s.locks[0]=true
			f.phase=f.LOWER
		elif frame==240:
			s.lift=s.LOW
			f.start_rollers(s,"cart")
		if frame<90: s.lift=lerpf(s.LOW,s.bridge,frame/90.)
		elif frame<175: s.progress=(frame-90)/85.
		elif frame<240: s.lift=lerpf(s.bridge,s.LOW,(frame-175)/65.)
		else: s.progress=(frame-240)/70.
		g.world.sync(s,1./30.)
		g.update_camera(1./30.)
		var look=-g.camera.basis.z
		if frame>0: peak=maxf(peak,look.angle_to(previous))
		previous=look
		if frame in [0,52,90,130,210,281]:
			var target=s.point(0,"lift") if frame<175 else s.point(0,"cart")
			var xy=g.camera.unproject_position(target)/g.hud.size
			print("Frame ",frame," deck ",xy)
			if frame<175 and (g.camera.is_position_behind(target) or xy.x<.18 or xy.x>.82 or xy.y<.18 or xy.y>.62):
				print("FAIL Receiving rollers outside usable loader view")
				errors+=1
			for j in 3:
				g.hud.queue_redraw()
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://evidence/relay-operator-%d.png"%frame)
	if peak>.125:
		print("FAIL Operator turn jumps ",peak)
		errors+=1
	print("Peak turn ",peak," camera errors ",errors)
	g.queue_free()
	await process_frame
	quit(1 if errors else 0)
