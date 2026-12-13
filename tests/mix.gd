extends SceneTree
var errors=0
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func run():
	var sound=preload("res://sound.gd").new()
	var s=preload("res://shift.gd").new(3)
	root.add_child(sound)
	s.started=true
	s.speed=-2.
	sound.update(s,false,true,.12)
	sound.update(s,false,true,.43)
	var mix=sound.channels
	check(mix.motor.playing and mix.tires.playing and mix.reverse.playing,"Rolling in reverse")
	check(mix.wiper.playing and mix.rain.playing,"Wet cab sweep")
	s.speed=0.
	sound.update(s,false)
	check(not mix.reverse.playing and mix.pressure.playing,"Pressure release on stop")
	s.busy="rollers"
	sound.update(s,false)
	check(mix.rollers.playing,"Roller loop enabled")
	s.busy=""
	sound.update(s,false)
	check(not mix.rollers.playing and mix.settle.playing,"Cargo settles at transfer")
	var jet=preload("res://air_traffic.gd").new()
	jet.position=Vector3(295,70,-158)
	sound.update(s,false,false,0.,jet)
	var start=mix.departure.pitch_scale
	var far_db=mix.departure.volume_db
	jet.position.x=0.
	sound.update(s,false,false,0.,jet)
	check(mix.departure.playing and mix.departure.volume_db>far_db,"Distant aircraft approaches")
	jet.position.x=-295.
	sound.update(s,false,false,0.,jet)
	check(start>1. and mix.departure.pitch_scale<1.,"Pitch falls after crossing")
	jet.visible=false
	sound.update(s,false,false,0.,jet)
	check(not mix.departure.playing,"Beyond the perimeter")
	jet.free()
	sound.update(s,true)
	check(mix.values().all(func(p):return not p.playing),"Mute clears all channels")
	# Let the asynchronous audio mixer retire stopped voices before exit.
	await preload("res://tests/audio_drain.gd").retire(self)
	sound.queue_free()
	await process_frame
	print("Mix errors ",errors)
	quit(1 if errors else 0)
