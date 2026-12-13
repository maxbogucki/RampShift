extends SceneTree
var game
var failed=0
func _initialize(): call_deferred("run")
func check(value,label):
	print("PASS " if value else "FAIL ",label)
	if not value: failed+=1
func key(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	for down in [true,false]:
		e.pressed=down
		Input.parse_input_event(e)
		for i in 2: await process_frame
func tap(k):
	if not game.hud.buttons.has(k):
		check(false,"Missing "+k)
		return
	var e=InputEventScreenTouch.new()
	e.index=1
	e.position=root.get_final_transform()*game.hud.buttons[k].get_center()
	for down in [true,false]:
		e.pressed=down
		Input.parse_input_event(e)
		for i in 2: await process_frame
func shot(label):
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/school-"+label+".png")
	var buttons=game.hud.buttons
	for k in buttons:
		for other in buttons:
			if k<other and buttons[k].intersects(buttons[other]): check(false,label+" overlap "+k+" "+other)
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	var book=game.career
	game.command("action")
	game.command("action")
	game.view=2
	var original=game.s
	var crew=game.crew
	var school=game.school
	await key(KEY_T)
	await shot("intro")
	var clock=original.elapsed
	var progress=original.progress
	check(school.active and school.choosing and original.busy=="rollers","School pauses active job")
	await tap("action")
	for drill in 4:
		var s=game.s
		check(s.custom and s.operator and school.selected==drill and s!=original,"Separate practice "+str(drill))
		await shot("task"+str(drill))
		for j in 26:
			if school.passed: break
			var step=s.plan(true)
			if step[1]=="drive":
				for i in 1800:
					var gap=step[2]-s.tug.x
					game.hud.holds[2]="brake" if absf(gap)<.07 else "s" if gap<0 else "w"
					if absf(gap)<5.: game.hud.holds[3]="creep"
					else: game.hud.holds.erase(3)
					game._process(1./60)
					if school.passed: break
				game.hud.holds.clear()
				continue
			if step[1]=="dock":
				for i in 300:
					game.hud.holds.clear()
					if s.loader.x>.015: game.hud.holds[2]="a"
					elif s.loader.y>.051: game.hud.holds[2]="w"
					else: break
					game._process(1./60)
				game.hud.holds.clear()
			if step[1]=="bay":
				await shot("bay")
				await tap("list")
				check(game.hud.manifest,"Inspect bay assignment")
				await tap("list")
				await tap("bay3")
				continue
			game.command("action")
			game.hud.holds[2]="action"
			for i in 600:
				game._process(1./60)
				if s.busy=="": break
			game.hud.holds.clear()
		await shot("pass"+str(drill))
		check(school.passed and school.completed[drill] and s.collisions==0,"Drill passed "+str(drill))
		if not school.passed: break
		check(original.elapsed==clock and original.progress==progress and book.records.is_empty() and game.checkpoint.data.is_empty(),"No career mutations")
		game._process(.65)
		await tap("action")
	check(school.course.on and school.selected==4,"Driving course follows loading")
	await shot("start-course")
	var course=school.course
	var driver=game.s
	game.set_process(false)
	game.hud.holds[1]="w"
	for i in 800:
		game._process(1./60)
		if course.reason!="": break
	check(course.reason=="Missed gate 2" and not school.passed,"Straight line misses gate")
	await shot("missed")
	await key(KEY_R)
	driver=game.s
	game._process(.05)
	var seen=0
	for i in 2400:
		game.hud.holds.clear()
		var err=atan2(course.path(driver.tug.x+4.5)-driver.tug.y,4.5)-driver.heading
		game.hud.holds[1]="w" if driver.tug.x<35.6 else "brake"
		if driver.tug.x>32.: game.hud.holds[2]="creep"
		if absf(err)>.025: game.hud.holds[3]="d" if err>0. else "a"
		game._process(1./60)
		if seen==0 and driver.tug.x>-.5:
			seen=1
			await shot("curve")
		if seen==1 and driver.tug.x>22.:
			seen=2
			root.size=Vector2i(390,844)
			await shot("last-gate")
		if school.passed or course.reason!="": break
	game.hud.holds.clear()
	print("Course end ",driver.tug," ",driver.heading," ",course.cleared," ",course.reason)
	check(school.passed and school.completed.count(true)==5 and driver.collisions==0,"Train parks clear")
	await shot("pass4")
	game._process(.65)
	game.set_process(true)
	await tap("action")
	check(school.approach.active and not course.scene.visible,"Loader follows the lane change")
	await tap("menu")
	check(not course.scene.visible,"No drill cones on main stand")
	check(not school.active and game.s==original and game.view==2 and game.crew==crew and original.progress>progress,"Resume original shift and camera")
	root.size=Vector2i(390,844)
	await key(KEY_TAB)
	await shot("tools")
	await tap("training")
	await shot("portrait")
	await tap("drill2")
	await tap("action")
	await shot("reverse")
	var gauge=Rect2(game.hud.size.x/2-206,299,412,90)
	check(not game.hud.buttons.lessons.intersects(gauge),"Portrait lessons clear brake gauge")
	await tap("reset")
	check(school.selected==2 and game.s.tug.x==-14.,"Retry reverse leg")
	await tap("lessons")
	await tap("cancel")
	check(game.s==original and not school.active,"Exit from menu retains original flight")
	game.queue_free()
	await process_frame
	print("School errors ",failed)
	quit(1 if failed else 0)
