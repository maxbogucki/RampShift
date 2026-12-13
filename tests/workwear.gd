extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func shot(name,eye,aim):
	game.camera.look_at_from_position(eye,aim)
	game.reflection.sync(game.camera,game.world,game.s,.5)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/crew-"+name+".png")
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.muted=true
	game.hud.clean=true
	var w=game.world
	var actor=w.marshallers[0]
	var p=actor.position
	actor.rotation.y=0.
	await shot("vest",p+Vector3(.68,1.46,1.6),p+Vector3.UP*1.36)
	w.set_day(true)
	await shot("day",p+Vector3(.8,1.28,2.03),p+Vector3.UP*.935)
	await shot("visor",p+Vector3(-.36,1.66,.51),p+Vector3.UP*1.617)
	w.set_day(false)
	await shot("loader",Vector3(4.7,6.3,7.4),Vector3(1.9,5.41,4.5))
	var kit=w.uniform_builder
	check(kit.meshes.size()==5,"Shared body and clothing parts")
	var corners=0
	for key in kit.meshes:
		var mesh=kit.meshes[key]
		var arrays=mesh.surface_get_arrays(0)
		corners+=arrays[Mesh.ARRAY_INDEX].size()
		var valid=true
		for normal in arrays[Mesh.ARRAY_NORMAL]:
			if not normal.is_finite() or not normal.is_normalized(): valid=false
		check(valid,"Unit normals "+key)
	var feet=actor.legs[0].global_transform*kit.meshes.trousers.get_aabb()
	check(absf(feet.position.y)<.02,"Boot to apron")
	print("Unique triangles ",corners/3)
	check(corners/3<3600,"Shared geometry budget")
	game.queue_free()
	await process_frame
	print("Workwear errors ",errors)
	quit(1 if errors else 0)
