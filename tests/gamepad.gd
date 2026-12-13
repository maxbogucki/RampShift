extends SceneTree
var game
var failures=0
func _initialize(): call_deferred("run")
func check(value,msg):
	print("PASS " if value else "FAIL ",msg)
	if not value: failures+=1
func key(code):
	var event=InputEventJoypadButton.new()
	event.button_index=code
	event.pressed=true
	Input.parse_input_event(event)
	await process_frame
	event.pressed=false
	Input.parse_input_event(event)
	await process_frame
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	await process_frame
	await key(JOY_BUTTON_START)
	await key(JOY_BUTTON_DPAD_DOWN)
	check(game.hud.board and game.hud.selected==1,"Gamepad navigates roster")
	await key(JOY_BUTTON_DPAD_UP)
	await key(JOY_BUTTON_A)
	check(not game.hud.board,"Gamepad starts flight")
	await key(JOY_BUTTON_X)
	check(game.view==1,"Gamepad changes view")
	await key(JOY_BUTTON_BACK)
	await key(JOY_BUTTON_X)
	check(game.walk.active and not game.hud.menu,"Controller opens walkaround")
	await key(JOY_BUTTON_DPAD_UP)
	check(game.walk.station==6 and game.walk.unit==3,"Controller reads freight card")
	await key(JOY_BUTTON_DPAD_DOWN)
	check(game.walk.station==0 and game.s.penalties==0,"Controller cycles without recovery")
	await key(JOY_BUTTON_B)
	check(not game.walk.active and game.view==1,"Controller returns to cab")
	await key(JOY_BUTTON_A)
	check(not game.s.locks[0],"Gamepad performs handoff")
	game.s.speed=4.
	var scope=preload("res://lane.gd")
	var dry=scope.stopping_point(game.s)
	game.s.weather="Rain"
	check(scope.stopping_point(game.s)>dry,"Rain extends stop prediction")
	game.s.speed=-4.
	check(scope.stopping_point(game.s)<game.s.tug.x,"Reverse estimate points behind tug")
	game.start_flight(0)
	game.checkpoint.data=[0,8,130000,0,0,0,0,0]
	await key(JOY_BUTTON_START)
	await key(JOY_BUTTON_A)
	check(game.s.job==5 and game.s.collected==3,"Default action resumes late checkpoint")
	await key(JOY_BUTTON_RIGHT_STICK)
	check(game.hud.guide,"Gamepad guide")
	await key(JOY_BUTTON_B)
	game.start_flight(0)
	await key(JOY_BUTTON_START)
	await key(JOY_BUTTON_B)
	check(game.s.job==5 and not game.hud.board,"Board cancel returns to secured load")
	game.start_flight(0)
	await key(JOY_BUTTON_START)
	await key(JOY_BUTTON_X)
	check(game.s.job==5 and not game.hud.board,"Gamepad direct resume")
	game.start_flight(0)
	game.career.records["AX 763"]=[2,1100,255]
	await key(JOY_BUTTON_START)
	await key(JOY_BUTTON_DPAD_DOWN)
	await key(JOY_BUTTON_A)
	check(game.hud.confirm and not game.hud.board,"Switching away asks first")
	await key(JOY_BUTTON_B)
	check(game.hud.board and game.resume_selected(),"Cancel returns to saved flight")
	await key(JOY_BUTTON_DPAD_DOWN)
	await key(JOY_BUTTON_A)
	await key(JOY_BUTTON_A)
	check(game.s.flight==1 and not game.s.started,"Confirm new flight")
	await key(JOY_BUTTON_START)
	await key(JOY_BUTTON_B)
	check(game.s.flight==1 and not game.s.started,"Board exit preserves confirmed new flight")
	game.crew.choose(game.Crew.PAIR,game.s)
	var saved=game.s
	var day=game.world.day
	var weather=game.world.weather
	var slot=game.checkpoint.data.duplicate()
	await key(JOY_BUTTON_BACK)
	await key(JOY_BUTTON_Y)
	await key(JOY_BUTTON_DPAD_DOWN)
	await key(JOY_BUTTON_DPAD_DOWN)
	await key(JOY_BUTTON_A)
	check(game.school.active and game.school.selected==2 and game.s.weather=="Rain","Controller starts practice")
	await key(JOY_BUTTON_B)
	check(game.school.active and not game.school.choosing,"B brakes without abandoning reverse")
	if game.school.active:
		var leg=game.s
		game.s.collisions=1
		game.s.straighten(game.s.DEPOT+4.)
		game._process(.1)
		check(not game.school.passed and not game.school.completed[2],"Contact requires clean retry")
		await key(JOY_BUTTON_DPAD_DOWN)
		check(game.s!=leg and game.s.collisions==0,"Controller retry")
		await key(JOY_BUTTON_START)
		check(game.school.choosing,"Controller opens all drills")
		await key(JOY_BUTTON_B)
	check(game.s==saved and game.crew.mode==game.Crew.PAIR and game.world.weather==weather and game.world.day==day and game.checkpoint.data==slot,"Crew, save and weather return")
	await key(JOY_BUTTON_BACK)
	await key(JOY_BUTTON_Y)
	await key(JOY_BUTTON_DPAD_DOWN)
	await key(JOY_BUTTON_DPAD_DOWN)
	await key(JOY_BUTTON_A)
	check(game.school.course.on,"Controller enters lane change")
	await key(JOY_BUTTON_BACK)
	check(game.s==saved and not game.school.course.on and not game.school.active,"Back returns from lane change")
	game.queue_free()
	await process_frame
	print("Input failures ",failures)
	quit(1 if failures else 0)
