extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func shot(label):
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png("res://evidence/shafts-"+label+".png")
	return img
func compare(a,b):
	var bright=0
	var dark=0
	var center=0
	var peak=0.
	for y in range(0,a.get_height(),2):
		for x in range(0,a.get_width(),2):
			var d=a.get_pixel(x,y).get_luminance()-b.get_pixel(x,y).get_luminance()
			if d>.012:
				bright+=1
				if x>a.get_width()*.42 and x<a.get_width()*.58 and y>a.get_height()*.45 and y<a.get_height()*.55: center+=1
			if d<-.012: dark+=1
			peak=maxf(peak,d)
	print("Above threshold ",bright," darker ",dark," center ",center," peak ",peak)
	return [bright,dark,center,peak]
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.hud.clean=true
	game.set_process(false)
	var mist=game.world.scatter
	game.camera.look_at_from_position(Vector3(-1,2.,15.),Vector3(-1,5.,0.))
	game.reflection.sync(game.camera,game.world,game.s,.5)
	mist.visible=false
	var base=await shot("base")
	mist.adjust(false,"Clear",false)
	var night=await shot("clear")
	var score=compare(night,base)
	mist.adjust(false,"Storm",false)
	var storm=await shot("storm")
	var wet=compare(storm,base)
	check(score[0]>150 and wet[0]>score[0] and wet[1]<20,"Brighter shafts in haze")
	check(wet[2]==0 and wet[3]<.55,"Opaque loader blocks scattered light")
	game.update_camera(0.)
	game.world.set_day(false)
	await shot("opening")
	game.world.set_day(true)
	check(not mist.visible,"No daylight scattering")
	game.world.set_day(false)
	game.graphics(true)
	check(not mist.visible,"No Eco scattering")
	game.graphics(false)
	check(mist.visible,"Full night scattering restored")
	game.queue_free()
	await process_frame
	print("Scatter errors ",errors)
	quit(1 if errors else 0)
