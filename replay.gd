extends RefCounted
# Short-lived keyframes for the current job only. No user input, audio,
# world nodes, checkpoint objects or player data are written to disk.
const Shift=preload("res://shift.gd")
const MAX_FRAMES=2400
const RATE=[1.,2.,4.,.5]
const STATIC=["flight","atlas","custom","LIMIT","weather","speed_limit","start_job","KG","packs","IDS","arrival"]
const LINEAR=["loader_turn","loader_yaw","loader_distance","tug","speed","steering","lift","bridge","loader","release_time","cones","chocks","door"]
const STATE=["loader_driving","job","collected","busy","duration","target","moving","destination","started","operator","precision","paused_actuator","auto_brake","assisted","jogging","start_support","dock_offset","initial_height","contact","finished","confirmed_unit","collisions","penalties"]
var frames=[]
var cursor=0
var interval=.125
var active=false
var paused=false
var playhead=0.
var rate=0
var stand
var saved
var marks=[]
var playback

func reset():
	frames.clear()
	marks.clear()
	stand=null
	cursor=0
	interval=.125

func capture(s):
	if stand!=s:
		reset()
		stand=s
	if frames:
		var last=frames.back()
		if last.finished: return
		if s.elapsed-last.elapsed<interval and not s.finished: return
	if frames.size()>=MAX_FRAMES:
		# Keep the entire shift even during long sessions. Reduce sample
		# density rather than continually growing a mobile memory buffer.
		frames=frames.slice(0,frames.size(),2)
		interval*=2.
	var row={"elapsed":s.elapsed,"heading":s.heading,"progress":s.progress,"angles":s.angles.duplicate(),"carts":s.carts.duplicate(),"places":s.places.duplicate(),"locks":s.locks.duplicate()}
	for key in STATE: row[key]=s.get(key)
	for key in LINEAR: row[key]=s.get(key)
	frames.append(row)

func sample(time):
	playhead=clampf(time,frames[0].elapsed,frames.back().elapsed)
	while cursor>0 and frames[cursor].elapsed>playhead: cursor-=1
	while cursor+1<frames.size() and frames[cursor+1].elapsed<=playhead: cursor+=1
	var a=frames[cursor]
	var b=frames[mini(cursor+1,frames.size()-1)]
	var duration=b.elapsed-a.elapsed
	var t=(playhead-a.elapsed)/duration if duration>0. else 0.
	# Recovery is an instantaneous move. Never slide through an obstruction.
	if a.loader.distance_to(b.loader)>2.*duration+.15 or a.tug.distance_to(b.tug)>4.51*duration+.1 or b.penalties-a.penalties>=50: t=0.
	var s=playback
	for key in STATE: s.set(key,a[key])
	for key in LINEAR: s.set(key,lerp(a[key],b[key],t))
	s.elapsed=playhead
	s.locks=a.locks.duplicate()
	s.places=a.places.duplicate()
	s.heading=lerp_angle(a.heading,b.heading,t)
	for i in 4:
		s.carts[i]=a.carts[i].lerp(b.carts[i],t)
		s.angles[i]=lerp_angle(a.angles[i],b.angles[i],t)
	s.progress=lerpf(a.progress,b.progress if a.busy==b.busy else 1.,t)
	return s

func available(game):
	return stand==game.s and game.s.finished and frames.size()>1 and frames.back().finished and frames.back().elapsed>frames.front().elapsed

func open(game):
	if not available(game): return
	saved=[game.view,game.orbit,game.pitch,game.zoom,game.hud.clean]
	marks.clear()
	var seen=[]
	for row in frames:
		if row.moving<0 or row.moving in seen: continue
		marks.append(row.elapsed)
		seen.append(row.moving)
	active=true
	paused=false
	cursor=0
	rate=0
	game.hud.clean=false
	game.hud.menu=false
	game.hud.holds.clear()
	game.hud.drag.clear()
	game.view=0
	game.orbit=0.
	game.pitch=0.
	game.zoom=1.
	game.sound.update(stand,true)
	playback=Shift.new(stand.flight)
	for key in STATIC: playback.set(key,stand.get(key))
	seek(game,frames[0].elapsed)

func close(game):
	active=false
	game.view=saved[0]
	game.orbit=saved[1]
	game.pitch=saved[2]
	game.zoom=saved[3]
	game.hud.clean=saved[4]
	game.hud.holds.clear()
	game.hud.drag.clear()
	game.world.last_loader_z=stand.loader.y
	game.world.last_loader_distance=stand.loader_distance
	game.world.sync(stand,0.)
	game.update_camera(0.)
	game.hud.queue_redraw()
	playback=null
	saved=null

func seek(game,time):
	sample(time)
	game.world.last_loader_z=playback.loader.y
	game.world.last_loader_distance=playback.loader_distance
	game.world.active_unit=-1
	render(game,0.)

func render(game,dt):
	game.world.sync(playback,dt,0.,playback.auto_brake)
	# Borrow the view rig only while drawing. Input and scoring always see
	# the completed shift, even when viewing the first frame of a replay.
	game.update_camera(dt,playback)
	game.hud.queue_redraw()

func update(game,dt):
	var advance=0. if paused else minf(.18,dt)*RATE[rate]
	if advance>0.:
		sample(playhead+advance)
		if playhead>=frames.back().elapsed: paused=true
	render(game,advance)

# Dragging the time rail inspects a frozen frame. Use Play to resume from
# that exact point, even after a focus change or screen rotation.
func scrub(h,x):
	if not active or h.clean or not h.buttons.has("scrub"): return
	var rail=h.buttons.scrub
	var ratio=clampf((x-rail.position.x-12.)/(rail.size.x-24.),0.,1.)
	paused=true
	seek(h.root,lerpf(frames.front().elapsed,frames.back().elapsed,ratio))

func handle(game,k):
	match k:
		"cancel","replay","menu": close(game)
		"action":
			if playhead>=frames.back().elapsed:
				seek(game,frames[0].elapsed)
				paused=false
			else: paused=not paused
		"left","right": seek(game,playhead+(-10. if k=="left" else 10.))
		"previous","next": rate=posmod(rate+(1 if k=="previous" else -1),RATE.size())
		"list":
			if marks.is_empty(): return
			var goal=marks.front()
			for mark in marks:
				if mark>playhead+.001:
					goal=mark
					break
			seek(game,goal)
		"camera":
			game.view=(game.view+1)%game.views.size()
			game.orbit=0.
			game.pitch=0.
			game.zoom=1.
			game.update_camera(0.,playback)
		"clean": game.hud.clean=not game.hud.clean

func stamp(t):
	return "%02d:%02d"%[int(t)/60,int(t)%60]

func draw(h):
	if h.clean: return
	var x=h.size.x*.5-350.
	var y=h.size.y-119
	var start=frames.front().elapsed
	var length=frames.back().elapsed-start
	var progress=(playhead-start)/length
	var game=h.root
	h.box(Rect2(22,20,333,67),h.NAVY)
	h.words(Vector2(41,61),"REPLAY    /    "+stamp(playhead-start)+"   of   "+stamp(length),20,h.MINT,true)
	if not marks.is_empty():
		h.button("list",Rect2(h.size.x*.5-109,98 if h.size.x<1080 else 20,218,66),"M    Next pallet",h.NAVY,h.MINT,18)
	h.button("camera",Rect2(h.size.x-408,20,184,67),"C    "+game.views[game.view])
	h.button("cancel",Rect2(h.size.x-212,20,190,67),"Esc    Results")
	h.box(Rect2(x,y-46,700,144),h.NAVY,16)
	h.buttons["scrub"]=Rect2(x,y-46,700,66)
	var start_x=x+12
	var rail_y=y-10
	h.box(Rect2(start_x,rail_y-3,676,6),Color("496478"),3)
	if progress>0.: h.box(Rect2(start_x,rail_y-3,676*progress,6),h.MINT,3)
	for mark in marks:
		var px=start_x+676*(mark-start)/length
		h.draw_line(Vector2(px,rail_y-11),Vector2(px,rail_y+11),h.AMBER,4.)
	var point=Vector2(start_x+676*progress,rail_y)
	h.draw_circle(point,12,h.NAVY)
	h.draw_circle(point,9,h.WHITE)
	h.button("left",Rect2(x+12,y+23,119,63),"-10 s")
	h.button("action",Rect2(x+141,y+23,176,63),"Replay" if playhead>=frames.back().elapsed else "Play" if paused else "Pause",h.MINT,h.NAVY)
	h.button("right",Rect2(x+327,y+23,119,63),"+10 s")
	h.button("previous",Rect2(x+456,y+23,108,63),str(RATE[rate])+"×")
	h.button("clean",Rect2(x+574,y+23,114,63),"Hide")
