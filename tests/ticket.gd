extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(value,msg):
	print("PASS " if value else "FAIL ",msg)
	if not value: errors+=1
func shot(label):
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/ticket-"+label+".png")
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	var w=game.walk
	for flight in [0,1,2,3,4,5,-1]:
		if flight<0:
			game.dispatch.choice=[6,2,1]
			game.dispatch.stage=2
		game.start_flight(flight)
		var s=game.s
		game.command("walk")
		game.command("previous")
		check(w.unit>=0 and w.station==6 and w.clear(s,w.position),"Freight viewpoint "+str(flight))
		var correct=true
		for card in game.world.placards:
			var i=card[1]
			if card[2] and not (s.IDS[i] in card[0].text and str(s.KG[i]) in card[0].text and ("/   "+s.SLOTS[s.BAYS[i]-1]) in card[0].text): correct=false
			if game.world.tickets[i].get_shader_parameter("kind")!=float(s.packs[i]): correct=false
		check(correct,"Identifiers, masses and symbols "+str(flight))
		await shot(str(flight))
		game.command("walk")
	game.s.places=["store","store","store","air","air","air"]
	game.world.sync(game.s,.1)
	game.command("walk")
	game.command("previous")
	check(game.walk.unit==0,"Stored unit after outbound loading")
	await shot("store")
	game.command("walk")
	game.s.places=["air","air","air","lift","bridge","cart"]
	game.s.moving=5
	game.command("walk")
	game.command("previous")
	check(w.station==5,"Unavailable ticket falls back to loader")
	game.command("camera")
	check(w.station==0,"Skip missing card when cycling forward")
	game.queue_free()
	await process_frame
	print("Ticket errors ",errors)
	quit(1 if errors else 0)
