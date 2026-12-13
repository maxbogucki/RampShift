extends SceneTree
class PadGame extends "res://ramp.gd":
	func active_pad(): return 7
	func stick_down(_pad): return true
func _initialize(): call_deferred("run")
func run():
	var g=PadGame.new()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	g.hud.holds[0]="w"
	for i in 30: g._process(.02)
	print("Full throttle with left stick held, speed ",g.s.speed)
	var ok=absf(g.s.speed-.675)<.001
	print("PASS Single creep scale" if ok else "FAIL Single creep scale")
	g.queue_free()
	await process_frame
	quit(0 if ok else 1)
