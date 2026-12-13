extends SceneTree
var errors=0
var game
func _initialize(): call_deferred("run")
func shot(name):
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var out=root.get_texture().get_image()
	out.save_png("res://evidence/hold-"+name+".png")
	return out
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.muted=true
	for flight in [0,4]:
		game.start_flight(flight)
		game.hud.clean=true
		game.view=3
		game.update_camera(0.)
		var w=game.world
		var panel=null
		for node in w.aircraft[int(game.s.atlas)].find_children("*","MeshInstance3D",true,false):
			for i in node.mesh.get_surface_count():
				var surface=node.get_surface_override_material(i)
				if surface is ShaderMaterial and surface.shader.resource_path.ends_with("cargo_floor.gdshader"): panel=[node,i,surface]
		if not panel:
			print("FAIL No deck material ",flight)
			errors+=1
			continue
		await shot("view"+str(flight))
		game.camera.look_at_from_position(Vector3(-2.22,5.48,.71),Vector3(.7,4.25,.64))
		var treated=await shot("detail"+str(flight))
		panel[0].set_surface_override_material(panel[1],null)
		var old=await shot("flat"+str(flight))
		var changed=0
		var amber=0
		for x in range(0,old.get_width(),2):
			for y in range(old.get_height()/2,old.get_height(),2):
				var pixel=treated.get_pixel(x,y)
				if absf(pixel.get_luminance()-old.get_pixel(x,y).get_luminance())>.04: changed+=1
				if pixel.r>pixel.b*1.8 and pixel.r>.37 and pixel.r>old.get_pixel(x,y).r+.06: amber+=1
		print("Floor ",flight," changed samples ",changed," warning paint ",amber)
		if changed<1200 or amber<20: errors+=1
		panel[0].set_surface_override_material(panel[1],panel[2])
	game.queue_free()
	await process_frame
	print("Deck visual errors ",errors)
	quit(1 if errors else 0)
