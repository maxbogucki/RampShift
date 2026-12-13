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
	root.get_texture().get_image().save_png("res://evidence/loader-"+label+".png")
func contains(point):
	var eye=game.camera
	if eye.is_position_behind(point): return false
	var xy=eye.unproject_position(point)/game.hud.size
	return xy.x>.15 and xy.x<.85 and xy.y>.12 and xy.y<.8
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.muted=true
	game.view=2
	game.hud.clean=true
	game.update_camera(0.)
	var s=game.s
	check(contains(Vector3(0,5.45,2.45)),"Loader starts facing the sill")
	await shot("front")
	var checks=0
	var missed=0
	var peak=0.
	var screenshots=[]
	var last=-game.camera.basis.z
	for step in 105:
		if s.finished: break
		game.command("action")
		for frame in 260:
			game._process(.1)
			var direction=-game.camera.basis.z
			peak=maxf(peak,last.angle_to(direction))
			last=direction
			if s.busy in ["rollers","lift"] and not (s.job==3 and s.collected<3):
				var i=s.moving if s.moving>=0 else s.places.find("lift")
				if i>=0:
					var p=game.world.units[i].position+Vector3.UP*.95
					if p.z>3.7 and p.z<12.1:
						checks+=1
						if not contains(p): missed+=1
						var tag=s.destination if s.busy=="rollers" else "lower"
						if tag not in screenshots and s.progress>.62:
							screenshots.append(tag)
							await shot(tag)
			if s.busy=="" and not s.assisted: break
	print("Visible ",checks-missed," / ",checks,"   peak rad ",peak)
	check(checks>200 and missed<checks*.03,"Track unit across bridge, lift and dolly")
	check(peak<.43,"Bounded camera turn rate")
	check(s.finished and s.valid_load(),"Turnaround complete")
	game.queue_free()
	await process_frame
	print("Sightline errors ",errors)
	quit(1 if errors else 0)
