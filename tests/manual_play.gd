extends SceneTree
var game
var failures=0
var pressed={}
func _initialize(): call_deferred("run")
func send(code,down):
	if pressed.get(code,false)==down: return
	pressed[code]=down
	var event=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=down
	Input.parse_input_event(event)
func tap(code):
	send(code,true)
	await process_frame
	send(code,false)
	await process_frame
func capture(name):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+name+".png")
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	for f in 12: await process_frame
	await tap(KEY_O)
	var s=game.s
	var legs=0
	for j in 115:
		if s.finished: break
		var step=s.plan()
		print(j," ",step," ",s.tug.x)
		if step[1]=="bay":
			await capture("bay-choice"+str(s.job))
			await tap([KEY_1,KEY_2,KEY_3][s.BAYS[s.job]-1])
			continue
		if step[1]=="drive":
			legs+=1
			for f in 1200:
				var gap=step[2]-s.tug.x
				var brake=absf(gap)<.076
				send(KEY_SHIFT,absf(gap)<5.4)
				send(KEY_W,gap>0 and not brake)
				send(KEY_S,gap<0 and not brake)
				send(KEY_SPACE,brake)
				await process_frame
				if f==50 and legs==4: await capture("manual-reverse")
				if brake and s.speed==0: break
			for k in [KEY_SHIFT,KEY_W,KEY_S,KEY_SPACE]: send(k,false)
			await process_frame
		else:
			send(KEY_E,true)
			await process_frame
			if s.busy!="":
				for f in 360:
					if s.busy=="": break
					if f==8:
						send(KEY_E,false)
						await process_frame
						var before=s.progress
						for n in 4: await process_frame
						if not s.paused_actuator or s.progress!=before: failures+=1
						send(KEY_E,true)
					if f==26 and j in [1,7,34,37,58]: await capture("manual"+str(j))
					await process_frame
			send(KEY_E,false)
			await process_frame
	await capture("manual-result")
	var passed=s.finished and legs==8 and s.collisions==0 and failures==0
	print("MANUAL ",passed," legs ",legs," hold errors ",failures," time ",s.elapsed," score ",s.score())
	game.muted=true
	for i in 8: await process_frame
	game.queue_free()
	for i in 5: await process_frame
	quit(0 if passed else 1)
