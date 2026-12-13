extends SceneTree
var game
var capture
var errors=0
func _initialize(): call_deferred("run")
func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: errors+=1
func measure(label):
	await create_timer(.16,true,false,true).timeout
	capture.clear_buffer()
	await create_timer(.45,true,false,true).timeout
	var pcm=capture.get_buffer(capture.get_frames_available())
	var power=Vector2.ZERO
	var peak=0.
	for sample in pcm:
		power+=sample*sample
		peak=maxf(peak,maxf(absf(sample.x),absf(sample.y)))
	power/=maxi(1,pcm.size())
	print(label," samples ",pcm.size()," power ",power," peak ",peak)
	check(pcm.size()>1000 and peak<.98,"Output headroom "+label)
	return power
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.camera.look_at_from_position(Vector3(0.,1.,0.),Vector3(0.,1.,-1.))
	capture=AudioEffectCapture.new()
	capture.buffer_length=1.5
	AudioServer.add_bus_effect(0,capture)
	var mixer=game.sound
	mixer.update(game.s,true)
	var player=mixer.channels.motor
	player.volume_db=-15.
	player.position=Vector3(-5.,1.,-4.)
	player.play()
	var left=await measure("left")
	player.position.x=5.
	var right=await measure("right")
	check(left.x>left.y*1.25 and right.y>right.x*1.25 and left.x>.00001,"Panning follows the source")
	player.position.x=37.
	var far=await measure("far")
	check(far.length()<right.length()*.25 and far.length()>0.,"Sound falls off with distance")
	mixer.update(game.s,true)
	var silent=await measure("muted")
	check(silent.length()<.00000001,"Mute is silent")
	var s=game.s
	s.started=true
	s.weather="Storm"
	s.speed=-4.5
	s.places=["cart","cart","cart","rack","rack","rack"]
	s.job=3
	game.view=1
	game.world.sync(s,.1)
	game.update_camera(0.)
	var low=0.
	# Measure only the engine. Keep pitch fixed to isolate gain from sample content.
	for speed in [.5,4.5]:
		s.speed=speed
		mixer.update(s,false,true)
		for other in mixer.channels.values():
			if other!=player: other.stop()
		player.pitch_scale=1.
		var power=await measure("cab motor "+str(speed))
		if speed<1.: low=power.length()
		else:
			check(power.length()>low*1.75,"Cab motor responds to speed")
			game.camera.position=player.position+Vector3(0,1,7.)
			var distant=await measure("chase motor")
			check(distant.length()>power.length()*.6,"No close camera gain spike")
	game.update_camera(0.)
	s.speed=-4.5
	var jet=game.world.departure
	jet.visible=true
	jet.position=Vector3(0.,55.,-157.)
	mixer.update(s,false,true,.12,jet)
	var inside=await measure("storm cab reverse")
	check(inside.length()>.00005 and inside.length()<.045,"Cab RMS budget")
	mixer.update(s,true)
	await preload("res://tests/audio_drain.gd").retire(self)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	game.queue_free()
	await process_frame
	print("Stereo errors ",errors)
	quit(1 if errors else 0)
