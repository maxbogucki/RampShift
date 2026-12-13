extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,txt):
	print("PASS " if ok else "FAIL ",txt)
	if not ok: errors+=1
func shot(label,close=false):
	game.hud.queue_redraw()
	game.update_camera(0.)
	if close:
		game.camera.look_at_from_position(Vector3(-29.,3.42,10),Vector3(-28.34,2.91,17.44))
		game.reflection.sync(game.camera,game.world,game.s,.5)
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/shed-"+label+".png")
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.muted=true
	game.start_flight(2)
	var s=game.s
	var w=game.world
	var board=w.warehouse
	s.weather="Rain"
	w.set_flight(s)
	s.straighten(s.DEPOT+4)
	s.started=true
	w.sync(s,0.)
	check(board.last==[1,0,0],"First assigned door")
	await shot("receive")
	var moves=0
	for n in 24:
		if s.collected==3: break
		var step=s.plan()
		var i=s.collected
		if step[1]=="drive": break
		s.action()
		if s.busy=="rollers":
			s.update(1.925)
			w.sync(s,0.)
			var id=s.IDS[s.moving]
			check(board.labels[i].text.contains(id) and board.labels[i].text.contains("ROLLING"),"Door follows "+id)
			if moves==1: await shot("send",true)
			if moves==2: await shot("middle")
			moves+=1
			s.update(2.1)
			w.sync(s,0.)
			check(board.labels[i].text.contains("SECURE"),"Restraint still open")
		w.sync(s,0.)
	check(moves==6 and board.last==[3,3,3],"All three bays exchanged")
	await shot("clear")
	game.start_flight(0)
	check(board.last==[0,0,0] and board.labels[0].text.contains("AX 102"),"Airside reset updates freight")
	game.queue_free()
	for f in 5: await process_frame
	print("Shed errors ",errors)
	quit(1 if errors else 0)
