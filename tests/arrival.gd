extends SceneTree
var errors=0
func _initialize(): call_deferred("run")
func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: errors+=1
func shot(name):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/gate-"+name+".png")
func run():
	var game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.dispatch.stage=3
	game.dispatch.aircraft=0
	game.dispatch.weather=4
	game.start_flight(-1)
	var s=game.s
	check(s.door==0 and s.loader.y==1. and not s.finished,"Arrive closed with loader withdrawn")
	check(not s.axis("door",1.) and not s.axis("dock",0.) and not s.axis("lift",s.HIGH),"Setup interlocks")
	check(not s.axis("cones",1.),"Sequence enforced")
	s.notice=0.
	for i in 6: await process_frame
	await shot("start")
	var sequence=[]
	for action in 120:
		if s.finished: break
		var current=s.plan()
		game.command("action")
		if current[1] in ["chocks","cones","door"]:
			sequence.append(current[0])
			for i in (22 if current[1]=="cones" else 9): await process_frame
			await shot(str(sequence.size()))
		for i in 240:
			if s.busy=="" and not s.assisted: break
			game._process(.16)
		await process_frame
	check(sequence==["Position chocks","Set out cones","Open cargo door","Close cargo door","Collect cones","Collect chocks"],"Setup and cleanup in order")
	check(s.finished and s.valid_load() and s.door==0 and s.chocks==0 and s.cones==0 and not s.collisions,"Custom departure released")
	check(game.career.records.is_empty() and game.checkpoint.data.is_empty(),"Unranked job isolated")
	await shot("end")
	game.command("board")
	game.start_flight(0)
	check(game.world.cone_set[2].position.is_zero_approx() and game.world.chock_set[0].position.is_zero_approx(),"Standard job resets equipment")
	game.queue_free()
	await process_frame
	print("Arrival errors ",errors)
	quit(1 if errors else 0)
