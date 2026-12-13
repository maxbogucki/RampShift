extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: errors+=1
func shot(label):
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/control-"+label+".png")
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.set_process(false)
	game.hud.clean=true
	game.view=2
	var s=game.s
	var w=game.world
	# The body under the bridge must leave both ram lanes clear.
	var clear=false
	for part in w.base.get_children():
		var poses=[]
		if part is MeshInstance3D: poses.append(part.transform)
		elif part is MultiMeshInstance3D:
			for i in part.multimesh.instance_count:
				poses.append(part.transform*part.multimesh.get_instance_transform(i))
		for pose in poses:
			if pose.origin.is_equal_approx(Vector3(0,.82,4.34)):
				clear=pose.basis.x.length()*.5<1.10-.075
	check(clear,"Bridge power unit stays between cylinder lanes")
	var station=w.station
	game.update_camera(0.)
	check(station.lamps.all(func(p):return p.material_override==w.paint(station.ACTIVE)),"Docked level secured")
	game.camera.look_at_from_position(station.panel.global_position+Vector3(.03,.124,.62),station.panel.global_position)
	await shot("locked")
	s.lift=s.LOW
	s.loader.y=1.
	w.sync(s,.1)
	check(station.lamps[1].material_override==w.paint(station.IDLE) and station.lamps[0].material_override==w.paint(station.HOLD) and station.scope.get_shader_parameter("levels")==Vector2(1,0),"Separated platforms")
	game.camera.look_at_from_position(station.panel.global_position+Vector3(.03,.124,.62),station.panel.global_position)
	await shot("undocked")
	s.loader.y=0.
	s.places[0]="lift"
	s.locks[0]=false
	w.sync(s,.1)
	check(station.lamps[2].material_override==w.paint(station.HOLD),"Released restraint")
	game.camera.look_at_from_position(station.panel.global_position+Vector3(.03,.124,.62),station.panel.global_position)
	await shot("released")
	var image=root.get_texture().get_image()
	var markers=[]
	for side in [-1,1]:
		for level in [-1,1]:
			var point=station.panel.to_global(Vector3(.156+.0365*side,.008+.082*level,.069))
			var px=Vector2i(root.get_final_transform()*game.camera.unproject_position(point))
			markers.append(image.get_pixelv(px).r)
	print("Levels ",markers)
	check(markers[1]>.7 and markers[2]>.7 and markers[3]<.35,"Bridge marker high and lift marker low")
	game.queue_free()
	await process_frame
	print("Station errors ",errors)
	quit(1 if errors else 0)
