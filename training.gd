extends RefCounted
# A drill borrows the renderer and controls, but runs a new simulation.
# Keep the original shift and partner objects untouched until the player returns.
const Shift=preload("res://shift.gd")
const Crew=preload("res://crew.gd")
const NAMES=["Dock the loader","Unload one pallet","Reverse to the shed","Load the correct bay","Loaded lane change","Loader approach"]
const BRIEF=[
	"Center the loader, close the gap and set the four support feet.",
	"Move the first unit from the hold to dolly 1 and latch it.",
	"Back three loaded dollies to the shed. Stop with D1 inside the green mark.",
	"Raise the pallet and check its bay in Cargo before loading it.",
	"Follow the mint line. Pass all three gates with four dollies and park the tug in the box.",
	"Drive the loader through the left turn. Straighten and stop in the marked staging box."
]
const DONE=[
	"All four support feet are down at the sill.",
	"The first inbound pallet is latched on dolly 1.",
	"The train is stopped and aligned with the shed.",
	"The outbound unit is locked in bay C.",
	"The full train cleared three gates and the tug is parked.",
	"The loader is lined up for final docking."
]
var saved=null
var selected=0
var choosing=false
var passed=false
var delay=0.
var active=false
var completed=[false,false,false,false,false,false]
var approach=preload("res://approach.gd").new()
var course=preload("res://course.gd").new()

func open(game):
	saved=[game.s,game.crew,game.view,game.orbit,game.pitch,game.zoom,game.world.day,game.hud.clean,game.last_eye,game.last_focus]
	active=true
	choosing=true
	passed=false
	game.hud.guide=false
	game.hud.clean=false
	game.hud.menu=false
	game.hud.holds.clear()
	game.hud.drag.clear()
	game.sound.update(game.s,true)

func start(game):
	course.hide()
	approach.hide()
	var s=Shift.new()
	s.custom=true
	s.started=true
	s.operator=true
	match selected:
		0:
			s.loader=Vector2(.22,1.)
			s.straighten(-6.)
			s.lift=s.LOW
			s.bridge=3.55
			s.precision=true
		1: pass
		2:
			s.job=3
			s.places=["cart","cart","cart","rack","rack","rack"]
			s.lift=s.LOW
			s.straighten(s.DEPOT+12.)
			s.weather="Rain"
		3:
			s.job=3
			s.collected=3
			s.places=["store","store","store","cart","cart","cart"]
			s.lift=s.LOW
		4: course.start(s)
		5: approach.start(s)
	s.start_job=s.job
	game.s=s
	game.crew=Crew.new()
	choosing=false
	passed=false
	delay=0.
	game.enter_stand()
	if course.on: course.show(game.world)
	if approach.active: approach.show(game.world)
	game.walk.wait_controls=true
	game.walk.wait_action=true

func close(game):
	course.hide()
	approach.hide()
	game.s=saved[0]
	game.crew=saved[1]
	game.enter_stand()
	game.view=saved[2]
	game.orbit=saved[3]
	game.pitch=saved[4]
	game.zoom=saved[5]
	game.world.set_day(saved[6])
	game.hud.clean=saved[7]
	game.last_eye=saved[8]
	game.last_focus=saved[9]
	game.update_camera(0.)
	game.walk.wait_controls=true
	game.walk.wait_action=true
	active=false
	choosing=false
	passed=false
	saved=null

func update(game,dt):
	if not active or choosing or passed: return
	var s=game.s
	if course.on: course.show(game.world)
	if approach.active: approach.show(game.world)
	if s.busy!="" or not s.parked() or s.collisions>0: return
	match selected:
		0: passed=s.loader==Vector2.ZERO and s.support()==1.
		1: passed=s.job==1 and s.places[0]=="cart" and s.locks[0]
		2: passed=s.aligned(0,s.DEPOT) and s.speed==0.
		3: passed=s.job==4 and s.places[3]=="air" and s.locks[3]
		4: passed=course.parked(s)
		5: passed=approach.ready()
	if passed:
		completed[selected]=true
		delay=.48
		game.hud.holds.clear()
		game.hud.drag.clear()

func handle(game,k):
	if not active: return false
	if game.hud.manifest:
		if k in ["cancel","list","action"]: game.hud.manifest=false
		return true
	if k in ["training","cancel","menu"]:
		close(game)
		return true
	if choosing:
		if k.begins_with("drill"): selected=int(k.right(1))
		elif k=="next": selected=posmod(selected+1,NAMES.size())
		elif k=="previous": selected=posmod(selected-1,NAMES.size())
		elif k=="action": start(game)
		return true
	if k in ["reset","recover"] or (game.s.collisions>0 and k=="action"):
		start(game)
		return true
	if k in ["lessons","board"]:
		choosing=true
		passed=false
		game.hud.holds.clear()
		game.hud.drag.clear()
		return true
	if passed:
		if k=="action" and delay<=0:
			if selected==NAMES.size()-1: close(game)
			else:
				selected+=1
				start(game)
		return true
	if approach.active:
		if k=="camera":
			game.view=2 if game.view==0 else 0
			game.orbit=0.
			game.pitch=0.
			game.zoom=1.
			game.update_camera(0.)
		return k not in ["graphics","sun"]
	if course.on:
		if k=="action": game.s.auto_brake=true
		return k not in ["camera","graphics","sun"]
	return k not in ["action","bay1","bay2","bay3","camera","list","graphics","sun"]

func draw(h):
	var x=h.size.x*.5-349
	var y=h.size.y*.5-291
	h.draw_rect(Rect2(Vector2.ZERO,h.size),Color("020b168f"))
	h.box(Rect2(x,y,698,582),Color("091623fa"),22)
	h.words(Vector2(x+32,y+50),"RAMP SCHOOL     /     "+str(completed.count(true))+" OF "+str(NAMES.size()),19,h.MINT,true)
	h.button("cancel",Rect2(x+446,y+19,220,65),"Esc    Back to shift",Color("243748"))
	if choosing:
		for i in NAMES.size():
			var r=Rect2(x+32,y+91+52*i,634,47)
			h.buttons["drill"+str(i)]=r
			h.box(r,Color("17433f") if selected==i else Color("172c40"))
			h.words(r.position+Vector2(22,31),"0"+str(i+1),21,h.MINT,true)
			h.words(r.position+Vector2(96,31),NAMES[i],22,h.WHITE,true)
			h.words(r.position+Vector2(502,31),"PASSED" if completed[i] else "READY",17,h.MINT if completed[i] else h.FAINT,true)
		h.draw_multiline_string(h.font,Vector2(x+35,y+432),BRIEF[selected],HORIZONTAL_ALIGNMENT_LEFT,627,22,-1,h.WHITE)
		h.button("action",Rect2(x+32,y+488,634,68),"E    Start drill",h.MINT,h.NAVY,22)
	else:
		h.words(Vector2(x+32,y+162),"Drill complete",37,h.MINT,true)
		h.words(Vector2(x+32,y+227),NAMES[selected],26,h.WHITE,true)
		h.draw_multiline_string(h.font,Vector2(x+32,y+282),DONE[selected],HORIZONTAL_ALIGNMENT_LEFT,622,22,-1,h.FAINT)
		h.words(Vector2(x+32,y+375),"Your original flight is paused.",20,h.FAINT)
		h.button("reset",Rect2(x+32,y+402,304,66),"Retry",Color("243748"))
		h.button("lessons",Rect2(x+348,y+402,318,66),"All drills",Color("243748"))
		h.button("action",Rect2(x+32,y+488,634,68),"E    Next drill" if selected<NAMES.size()-1 else "E    Back to shift",h.MINT,h.NAVY,22)

func coach(h,s,task):
	if task[1]=="drive": return
	var tip=""
	match task[1]:
		"dock":
			if absf(s.loader.x)>.035: tip="Steer left until the loader is centered." if s.loader.x>0 else "Steer right to center the loader."
			elif s.loader.y>.065: tip="Move forward to close the gap."
			else: tip="Hold the action button to set the feet."
		"bay": tip="Check the unit in Cargo, then choose its bay."
		"unlock": tip="Tap once to release the restraints."
		"lock": tip="Tap once to secure the load."
		"lift": tip="Hold to move the platform. Release to pause."
		"roll": tip="Hold to run the rollers. Release to pause."
	if s.busy!="": tip="Keep holding until the move is complete."
	if tip=="": return
	var y=308 if h.tall else 23
	var x=h.size.x*.5-254
	h.box(Rect2(x,y,508,72),Color("103039ed"))
	h.draw_string(h.bold,Vector2(x+8,y+43),tip,HORIZONTAL_ALIGNMENT_CENTER,492,18,h.MINT)
