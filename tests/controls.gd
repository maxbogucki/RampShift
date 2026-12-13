extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,desc):
	print("PASS " if ok else "FAIL ",desc)
	if not ok: errors+=1
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.command("menu")
	check(game.hud.menu,"Tools panel opens")
	game.command("clean")
	check(game.hud.clean,"Cinematic mode opens")
	game.command("cancel")
	check(not game.hud.clean and not game.hud.menu,"Escape restores interface")
	game.command("action")
	check(not game.s.locks[0],"Single action releases restraints")
	game.command("action")
	game.command("list")
	var pos=game.s.progress
	game._process(.13)
	check(game.s.progress==pos,"Manifest pauses motion")
	game.command("list")
	game._process(.13)
	check(game.s.progress>pos,"Motion resumes after manifest")
	game.command("reset")
	check(game.hud.confirm,"Restart asks before clearing")
	game.command("yes")
	check(game.s.elapsed==0 and not game.s.started and game.s.locks[0],"Restart restores initial state")
	game.s.finished=true
	game.command("action")
	check(not game.s.finished,"Keyboard starts new shift")
	game.s.job=3
	game.s.places=["cart","cart","cart","rack","rack","rack"]
	game.s.tug.y+=.09
	game.s.heading=.019
	game.s.angles[1]=.016
	game.s.action()
	check(game.s.assisted and game.s.penalties==0,"Minor steering error still permits assist")
	game.s.contact=true
	game.command("recover")
	check(not game.s.contact,"Recover resets contact")
	game.muted=true
	for j in 12: await process_frame
	game.queue_free()
	await process_frame
	quit(1 if errors else 0)
