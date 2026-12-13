extends SceneTree
const Road=preload("res://road.gd")
const Shift=preload("res://shift.gd")
var errors=0
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func _initialize(): call_deferred("run")
func run():
	for direction in [1.,-1.]:
		for hz in [15.,30.,60.,144.]:
			var s=Shift.new()
			var road=Road.new()
			var hits=[0,0,0,0,0]
			var peak=0.
			s.straighten(-9.)
			s.speed=direction*2.9
			road.update(s,0.)
			for f in int(hz*4):
				s.straighten(-9.+(f+1)*s.speed/hz)
				for hit in road.update(s,1./hz): hits[hit[0]]+=1
				peak=maxf(peak,road.bump)
			check(hits==[4,4,4,4,4] and peak>0. and peak<.01,"Two slab lengths "+str(hz)+" Hz "+str(direction)+" "+str(hits))
			s.straighten(23.)
			check(road.update(s,.016).is_empty(),"No sound on teleport")
			road.update(Shift.new(),.016)
			check(road.bump==0. and road.pitch==0. and not road.events,"New shift resets motion")
	var game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=false
	game.set_process(false)
	var sound=game.sound
	var s=game.s
	var mix=sound.channels
	sound.update(s,false)
	game.command("action")
	game._process(.02)
	check(mix.latch.playing and mix.latch.position==s.point(0,"air"),"Latch at bay")
	game.command("action")
	game._process(.12)
	var pos=mix.rollers.position
	game._process(.18)
	check(mix.rollers.position.x<pos.x and mix.rollers.playing,"Roller source follows the pallet")
	sound.road_noise([[3,Vector3(0.,.29,12.),.66,1.]])
	check(sound.axles[3].playing,"Third dolly voice")
	sound.update(s,true)
	check(sound.axles.all(func(a):return not a.playing) and mix.values().all(func(a):return not a.playing),"All voices muted")
	await preload("res://tests/audio_drain.gd").retire(self)
	game.queue_free()
	await process_frame
	print("Road errors ",errors)
	quit(1 if errors else 0)
