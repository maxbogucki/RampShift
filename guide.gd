extends RefCounted
# A paused job card. Build it from the live plan so cargo cues cannot
# fall behind when a player changes seats or takes over mid-move.
const Crew=preload("res://crew.gd")
const INK=Color("0a1521")
const PAPER=Color("f3f8fb")
const TEAL=Color("50edc5")
const DIM=Color("adbfce")
const GOLD=Color("ffb963")
const ROWS=[
	["W / S","Forward and reverse"],["A / D","Steer or align the loader"],
	["Shift","Creep for the final metre"],["Space","Brake the train"],
	["C","Cycle the seven cameras"],["M","Check the cargo manifest"],
	["O","Switch Guided and Operator"],["G","Choose a crew role"],
	["J","Toggle manual docking"],["F / P","Flight board or custom job"],
	["R","Straighten the train   -50"],["Tab","Tools and restart"],["I","Pause or resume"],["U","Resume from flight board"]
]

const TOUCH_ROWS=[
	["Up / down","Drive forward or reverse"],["Left / right","Steer or center the loader"],
	["Creep","Hold with a drive arrow"],["Brake","Stop the train"],
	["View","Cycle seven cameras"],["Drag","Look around the ramp"],
	["Cargo","Check the assigned bay"],["Operator","Hold to run the machinery"],
	["Crew","Choose a crew role"],["Dock","Turn on manual positioning"],
	["Recover","Straighten the train   -50"],["Tools","Controls and restart"],
	["Board","Choose or resume a flight"],["Custom","Build your own job"]
]

func hint(game):
	var message=instruction(game)
	if not game.hud.touch_ui(): return message
	return (message
		.replace("taps E","taps Clear driver")
		.replace("Tap E","Tap the action button")
		.replace("Hold E","Hold the action button")
		.replace("with S to","with the down arrow to")
		.replace("A / D","the side arrows")
		.replace("with W to","with the up arrow to")
		.replace("with W / S","with the stick" if game.hud.thumb.enabled and not game.s.manual_dock() else "with the arrows")
		.replace("Shift to creep","Creep to move slowly")
		.replace("Brake with Space","Tap Brake")
		.replace("with R.","in Tools.")
		.replace("with 1, 2 or 3.","on the screen."))

func instruction(game):
	var s=game.s
	var task=s.plan(true)
	if s.incoming:
		return "Drive forward and left along the arc, straighten and brake in the box. Tap E to hand off. E at the start drives for you."
	if game.crew.driving(s):
		if game.crew.mode==Crew.LOADER: return "The crew drives this leg. Wait for the train to stop, then take over the loader."
		if game.crew.mode==Crew.PAIR and not game.crew.signed_off: return "Player 2 taps E to clear the lane. Player 1 drives and brakes at the mark."
	elif game.crew.mode==Crew.DRIVER:
		return "The crew handles the cargo. Wait for the driving cue before moving the train."
	if s.assisted: return "The train is following the lane. Tap E to stop the assist and take control."
	if s.busy!="": return "Hold E to finish the movement. Release to pause." if s.operator else "Let the current movement finish before tapping again."
	if s.manual_dock():
		return "Back away with S to 84 cm. Hold E to secure the loader." if s.job==6 else "Center with A / D to within 3.5 cm. Move in with W to 6 cm. Hold E to dock."
	match task[1]:
		"drive":
			if s.operator and s.parked() and task.size()>3 and (absf(s.carts[task[3]].y-s.LANE)>.13 or absf(s.angles[task[3]])>=.05):
				return "D%d is off line. Pull forward to straighten, creep back or recover for 50 pts with R."%(task[3]+1)
			if s.operator: return "Drive with W / S. Hold Shift to creep. Brake with Space when the white bar reaches the green target."
			return "Tap E to follow the lane. If the train is too far off line, straighten it with R."
		"bay": return "Check Cargo for the assigned bay. Select A, B or C with 1, 2 or 3."
		"lock","unlock": return "Tap E once to change the restraints. Secure freight before moving the train or lift."
		_: return "Hold E to run the machinery. Release to pause." if s.operator else "Tap E once and watch the movement finish. The next action will appear automatically."

func draw(ui):
	var game=ui.root
	var s=game.s
	var x=ui.size.x*.5-500
	var y=ui.size.y*.5-304
	ui.draw_rect(Rect2(Vector2.ZERO,ui.size),Color("020b16aa"))
	ui.box(Rect2(x,y,1000,608),Color("091623fc"),20)
	ui.words(Vector2(x+36,y+48),"STAND 07     /     SHIFT PAUSED",16,TEAL,true)
	ui.words(Vector2(x+36,y+96),"Ramp guide",34,PAPER,true)
	ui.button("cancel",Rect2(x+751,y+30,215,65),"Esc    Resume",TEAL,INK,21)
	var controls=TOUCH_ROWS if ui.touch_ui() else ROWS
	for i in controls.size():
		var dx=x+36+480*(i/7)
		var dy=y+113+(i%7)*42
		ui.box(Rect2(dx,dy,92,37),Color("22394b"),6)
		ui.draw_string(ui.bold,Vector2(dx,dy+25),controls[i][0],HORIZONTAL_ALIGNMENT_CENTER,92,17,PAPER)
		ui.words(Vector2(dx+110,dy+25),controls[i][1],19,DIM)
	var bottom=y+416
	ui.box(Rect2(x+34,bottom,932,161),Color("103039"),12)
	var mode=Crew.MODES[game.crew.mode] if game.crew.mode!=Crew.SOLO else ("Operator" if s.operator else "Guided")
	ui.words(Vector2(x+58,bottom+34),"CURRENT TASK     /     "+mode.to_upper(),15,TEAL,true)
	var task=s.plan(true)[0] if s.busy=="" else "In motion    /    "+s.busy.capitalize()
	ui.words(Vector2(x+58,bottom+73),task,26,PAPER,true)
	ui.draw_multiline_string(ui.font,Vector2(x+58,bottom+111),hint(game),HORIZONTAL_ALIGNMENT_LEFT,869,20,-1,GOLD)
