extends SceneTree
var g
var down={}
func _initialize(): call_deferred("run")
func key(k,v):
	if down.get(k,false)==v: return
	down[k]=v
	var e=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=v
	Input.parse_input_event(e)
func run():
	g=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	for f in 6: await process_frame
	key(KEY_B,true)
	await process_frame
	key(KEY_B,false)
	await process_frame
	var s=g.s
	var f=g.freight
	var previous=-1
	var running=[]
	var r=f.relay
	for frame in 1050:
		if not f.active or f.phase==f.DONE: break
		if frame%6==0:
			# Only sample the guidance five times a second, one machine at a time.
			var truck=f.phase==f.SPOT and not f.parked
			var roller=f.rollers()
			var delta=preload("res://lane.gd").stopping_point(s)-4. if truck else f.forecast(s)
			var near=absf(delta)<(.125 if truck else f.limit_m())
			if previous!=f.phase:
				print("Phase ",f.phase," elapsed ",s.elapsed)
				previous=f.phase
			var ready=not f.release and not near
			key(KEY_SPACE,near)
			key(KEY_SHIFT,absf(delta)<.48)
			key(KEY_W,ready and (truck or roller) and delta<0)
			key(KEY_S,ready and (truck or roller) and delta>0)
			key(KEY_D,ready and not truck and not roller and delta<0)
			key(KEY_A,ready and not truck and not roller and delta>0)
		await process_frame
		for ch in ["motor","lift","rollers","latch","pressure","settle","click","clear"]:
			if g.sound.channels[ch].playing and not running.has(ch): running.append(ch)
	for k in down.keys(): key(k,false)
	for _idle in 5: await process_frame
	var stamp=s.elapsed
	var ok=f.phase==f.DONE and r.on and r.waiting and running.has("lift") and running.has("rollers")
	print("Cargo time ",stamp," channels ",running)
	for frame in 660:
		if r.stopped(): break
		if frame%6==0:
			var feed=r.leg==r.FEED
			var driving=r.leg==r.TRUCK
			var delta=atan2(r.lookahead(s),3.5)-s.heading
			var gap=36.-preload("res://lane.gd").stopping_point(s) if driving else -f.forecast(s)
			var brake=absf(gap)<(.58 if driving else f.limit_m())
			var ready=not r.release and (driving or feed)
			key(KEY_SPACE,brake)
			key(KEY_W,ready and not brake and gap>0.)
			key(KEY_S,ready and not brake and gap<0.)
			key(KEY_D,ready and driving and delta>.07)
			key(KEY_A,ready and driving and delta<-.07)
			key(KEY_SHIFT,feed and absf(gap)<.55)
		await process_frame
	for k in down.keys(): key(k,false)
	ok=ok and r.leg==r.SIGNED and s.places[0]=="dispatch" and s.locks[0]
	print("Delivery ",ok," time ",r.score(s,f)," drive split ",r.drive_split," stress ",r.peak_stress," position ",s.tug," leg ",r.leg," ",r.reason)
	key(KEY_R,true)
	await process_frame
	key(KEY_R,false)
	await process_frame
	ok=ok and r.waiting and g.s==s and s.elapsed==stamp and s.places[0]=="cart"
	key(KEY_F,true)
	await process_frame
	key(KEY_F,false)
	await process_frame
	ok=ok and not f.active and g.s.operator
	print("Retry to career ",ok)
	g.sound.update(g.s,true)
	await preload("res://tests/audio_drain.gd").retire(self)
	g.queue_free()
	for i in 6: await process_frame
	quit(0 if ok else 1)
