extends SceneTree
var failures=0
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func run():
	var game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	for f in 8: await process_frame
	var rig=game.mirrors
	check(rig.redraws==0,"No cab redraws in auto")
	game.view=1
	game.hud.clean=true
	for f in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/driving-mirrors.png")
	var originals=[]
	for i in 2:
		var pic=rig.displays[i].get_texture().get_image()
		originals.append(pic)
		pic.save_png("res://evidence/rear"+str(i)+".png")
		check(pic.get_pixel(3,3).a>.9 and not pic.is_invisible(),"Mirror image "+str(i))
	game.s.job=3
	game.s.places=["cart","cart","cart","rack","rack","rack"]
	game.s.action()
	var start=rig.redraws
	for f in 90: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/reverse-mirrors.png")
	check(game.s.speed<0 and rig.redraws-start<=46,"Alternating mirrors during reverse")
	for i in 2:
		var pic=rig.displays[i].get_texture().get_image()
		var changed=0
		for x in range(0,pic.get_width(),4):
			for y in range(0,pic.get_height(),4):
				if absf(pic.get_pixel(x,y).get_luminance()-originals[i].get_pixel(x,y).get_luminance())>.04: changed+=1
		check(changed>80,"Rear feed follows motion "+str(i))
	game.view=4
	start=rig.redraws
	for f in 12: await process_frame
	check(rig.redraws==start and not rig.faces[0].visible,"No cab work in chase")
	game.queue_free()
	await process_frame
	print("Mirror failures ",failures)
	quit(1 if failures else 0)
