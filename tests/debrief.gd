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
	root.get_texture().get_image().save_png("res://evidence/result-"+label+".png")
func tap(key):
	if not game.hud.buttons.has(key):
		check(false,"Missing "+key)
		return
	var e=InputEventScreenTouch.new()
	e.position=root.get_final_transform()*game.hud.buttons[key].get_center()
	for pressed in [true,false]:
		e.pressed=pressed
		Input.parse_input_event(e)
		await process_frame
		await process_frame
func dispatch_at(seconds):
	game.start_flight(4)
	var s=game.s
	s.places=["store","store","store","air","air","air"]
	s.job=6
	s.elapsed=seconds
	s.finished=true
	game._process(0.016)
	return s
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	for i in 4: game.career.records[game.Career.FLIGHTS[i].id]=[3,560,130]
	var s=dispatch_at(192.9)
	check(s.score()==424 and s.time_points()==-26 and game.career.stars()==14,"Late Boston breakdown")
	await shot("late")
	s.penalties=80
	s.collisions=1
	var report=preload("res://debrief.gd")
	check(report.handling_text(s)=="1 contact   /   -50 speed or recovery","Separate non-contact deductions")
	await shot("handling")
	s.collisions=125
	s.penalties=4950
	check(report.handling_text(s)=="125 contacts   /   -1200 other","Compact large deductions")
	await shot("many")
	s.penalties=0
	s.collisions=0
	await tap("list")
	check(game.hud.manifest,"Results lead to manifest")
	await tap("list")
	check(not game.hud.manifest and game.s==s,"Return without advancing")
	root.size=Vector2i(390,844)
	s=dispatch_at(108.4)
	check(s.score()==521 and game.previous_record==[2,424,193] and game.career.stars()==15,"Improved record")
	await shot("best")
	await tap("list")
	await shot("cargo")
	game.command("action")
	check(not game.hud.manifest and game.s==s,"Action exits manifest first")
	for status in [false,true]:
		s.finished=status
		for elapsed in [0.,.99,179.999,180.,180.001,199.,405.]:
			s.elapsed=elapsed
			for penalty in [0,25,300,800]:
				s.penalties=penalty
				var old=maxi(0,450+(maxi(0,int(s.LIMIT-elapsed)) if status else 0)-penalty-ceili(maxf(0,elapsed-s.LIMIT))*2)
				if old!=s.score(): check(false,"Changed score")
	game.queue_free()
	await process_frame
	print("Debrief errors ",errors)
	quit(1 if errors else 0)
