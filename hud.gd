extends Control
const NAVY=Color("0a1521ed")
const FAINT=Color("9db4c4")
const WHITE=Color("f3f8fb")
const MINT=Color("50edc5")
const AMBER=Color("ffb963")
var root
const Portrait=preload("res://portrait.gd")
var tall=false
var touch_input=DisplayServer.is_touchscreen_available()
var buttons={}
var holds={}
var thumb=preload("res://thumb.gd").new()
var drag={}
var manifest=false
var sheet=preload("res://loadsheet.gd").new()
var confirm=false
var font=ThemeDB.fallback_font
var bold=FontVariation.new()
var menu=false
var clean=false
var board=false
var planner=false
var guide=false
var interrupted=false
var pause_on_focus_loss=true
var handbook=preload("res://guide.gd").new()
var switching=false
var selected=0
const Crew=preload("res://crew.gd")
const Career=preload("res://career.gd")
func _ready():
	bold.base_font=font
	bold.variation_embolden=.65
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_window().size_changed.connect(adapt)
	adapt()

func adapt():
	var window=get_window()
	if window.size.x<=0 or window.size.y<=0: return
	tall=window.size.y>window.size.x*1.36
	var goal=Vector2i(780,1240) if tall else Vector2i(1280,720)
	if window.content_scale_size!=goal:
		holds.clear()
		drag.clear()
		window.content_scale_size=goal
	queue_redraw()

func box(r,c,radius=10):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(radius)
	draw_style_box(style,r)

func words(p,t,sz,c=WHITE,strong=false):
	draw_string(bold if strong else font,p,str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func touch_ui():
	return tall or touch_input

func touch_text(text):
	if not touch_ui(): return text
	var drive_input="stick" if thumb.enabled and not root.s.manual_dock() else "arrows"
	return (text
		.replace("PRESS E OR TAP BELOW","TAP THE BUTTON")
		.replace("E FOR ASSIST","TAP FOR ASSIST")
		.replace("SHIFT TO CREEP","HOLD CREEP")
		.replace("HOLD E OR THE BUTTON","HOLD THE BUTTON")
		.replace("HOLD E TO LOCK","HOLD TO LOCK")
		.replace("M FOR CARGO","SEE CARGO")
		.replace("TOOLS > RECOVER OR R","TOOLS > RECOVER")
		.replace("Recover with R","Tools > Recover")
		.replace("R to recover","Tools > Recover")
		.replace("STRAIGHTEN   /   R TO RECOVER","STRAIGHTEN   /   TOOLS > RECOVER")
		.replace("Hold Shift to creep","Hold Creep")
		.replace("Drive with W / S","Drive with "+drive_input)
		.replace("A / D    Center loader","Left / right to center")
		.replace("W    Approach door","Up to approach")
		.replace("Hold S to withdraw","Hold down to withdraw")
		.replace("Tap E for each move","Tap for each move")
		.replace("A D align, W S travel","Arrows to align and travel")
		.replace("W to within 6 cm","Up to within 6 cm")
		.replace("Hold E to","Hold to")
		.replace("A / D","left / right")
		.replace("G to switch crew","Tap Crew to change")
		.replace("M for manifest","See Cargo")
		.replace("W or S",drive_input))

func button(key,r,t,c=NAVY,fg=WHITE,sz=19):
	if touch_ui():
		if key=="camera" and root.freight.relay.on: t="Cab" if root.view==0 else "Chase"
		elif key=="camera" and root.freight.active: t="Loader" if root.view==0 else "Side"
		elif key=="camera" and not root.school.approach.active and not root.s.incoming: t="View   /   "+root.views[root.view]
		elif key=="crew" and root.rush.active: t="Contracts"
		elif key=="crew": t="Crew   /   "+Crew.MODES[root.crew.mode]
		elif key=="precision": t="Dock   /   "+("Manual" if root.s.precision else "Assist")
		elif key=="creep" and root.freight.relay.chain.bonus.active: t="Fine"
		elif key=="creep": t="Boost" if root.rush.active or (root.freight.relay.on and root.freight.relay.leg==0) else ("Fine" if root.freight.active else "Creep")
		elif key=="brake": t="Brake"
		else:
			var cut=t.find("    ")
			if cut>0 and t.left(cut) in (["W","S","D","A"] if root.freight.active else [])+["X","Z","Y","T","K","M","J","E","F","G","H","I","U","P","B","L","N","R","V","Esc","Enter"]: t=t.substr(cut+4)
			t=touch_text(t)
		if tall:
			sz=maxi(sz,24 if key=="action" else 21)
			while sz>16 and bold.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>r.size.x-12: sz-=1
	buttons[key]=r
	box(r,MINT if holds.values().has(key) else c)
	draw_string(bold,r.position+Vector2(0,r.size.y/2+sz*.36),t,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,sz,NAVY if holds.values().has(key) else fg)

func _draw():
	var s=root.s
	var w=size.x
	var h=size.y
	buttons.clear()
	if root.replay.active:
		root.replay.draw(self)
		return
	if interrupted:
		var x=w*.5-295
		var y=h*.5-132
		draw_rect(Rect2(Vector2.ZERO,size),Color("030c18aa"))
		box(Rect2(x,y,590,264),Color("091623fa"),22)
		var challenge="RAMP RELAY" if root.freight.relay.on else "CARGO SPRINT" if root.freight.active else ("RAMP RUSH" if root.rush.active else "")
		if root.freight.relay.chain.state!=root.freight.relay.chain.OFF: challenge="CONTRACTS"
		var title="RAMP SCHOOL" if root.school.active else "STAND 07     /     "+("EX 007" if s.custom else Career.FLIGHTS[s.flight].id)
		words(Vector2(x+32,y+48),challenge if challenge!="" else title,17,MINT,true)
		words(Vector2(x+32,y+99),"Run paused" if challenge!="" else ("Drill paused" if root.school.active else "Flight paused"),34,WHITE,true)
		words(Vector2(x+32,y+143),"The clock and equipment are stopped.",19,FAINT)
		button("continue_shift",Rect2(x+32,y+169,526,68),"E    Resume",MINT,NAVY,22)
		return
	if root.freight.active:
		root.freight.draw(self,s)
		return
	if root.rush.active:
		root.rush.draw(self,s)
		return
	if root.walk.active:
		root.walk.draw(self)
		return
	var school=root.school
	if school.active and (school.choosing or school.passed):
		school.draw(self)
		return
	if school.approach.active:
		school.approach.draw(self)
		return
	if school.course.on:
		school.course.draw(self,s)
		return
	if guide:
		if tall: Portrait.guide(self)
		else: handbook.draw(self)
		return
	if planner:
		draw_planner()
		return
	if board:
		if tall: Portrait.board(self)
		else: draw_board()
		return
	if manifest and not confirm:
		sheet.draw(self)
		return
	if s.finished and not confirm:
		preload("res://debrief.gd").draw(self)
		return
	if clean and not s.finished and not manifest and not confirm:
		return
	if s.incoming and not confirm:
		s.incoming.draw(self)
		return
	box(Rect2(22,20,302,79),NAVY)
	for i in 3:
		draw_line(Vector2(43+i*9,58),Vector2(54+i*9,37),MINT,5)
	words(Vector2(90,59),"RAMP SCHOOL" if school.active else "RAMPSHIFT",23,WHITE,true)
	if school.active:
		words(Vector2(43,84),school.NAMES[school.selected],15,MINT,true)
	else:
		words(Vector2(43,84),("EX 007" if s.custom else Career.FLIGHTS[s.flight].id)+"    /    STAND 07    •    "+("AT-44" if s.atlas else "767-300F"),14,FAINT,true)
	var left=int(s.LIMIT)-s.report_seconds()
	var clock="%s%02d:%02d"%["+" if left<0 else "",absi(left)/60,absi(left)%60]
	box(Rect2(w-355,20,333,79),NAVY)
	if school.active:
		words(Vector2(w-330,49),"PRACTICE",16,MINT,true)
		words(Vector2(w-330,81),"No deadline",22,WHITE,true)
	else:
		words(Vector2(w-333,47),"TIME LEFT" if left>=0 else "OVERTIME",14,FAINT,true)
		words(Vector2(w-334,82),clock,28,AMBER if left<90 else WHITE,true)
		words(Vector2(w-210,47),"SCORE",14,FAINT,true)
		words(Vector2(w-211,82),s.score(),27,WHITE,true)
	button("list",Rect2(w-125,31,92,56),"Cargo",Color("243748"),MINT,18)
	if tall and not menu and s.started:
		for i in 6:
			box(Rect2(w/2-114+i*39,271,32,8),MINT if i<s.job else (AMBER if i==s.job else Color("374758")),3)
	if w>=1024 and not tall and not school.active:
		box(Rect2(w/2-154,20,308,79),NAVY)
		words(Vector2(w/2-133,50),("UNLOAD" if s.job<3 else "EXCHANGE" if s.collected<3 else "RELOAD" if s.job<6 else "DISPATCH")+"      /      %d OF 6"%s.job,17,WHITE,true)
		for i in 6:
			box(Rect2(w/2-132+i*45,68,39,7),MINT if i<s.job else (AMBER if i==s.job else Color("374758")),3)
	var crew=root.crew
	var step=s.plan()
	var y=h-137-(253 if tall and (s.started or s.operator or menu) else 40 if tall else 0)
	var active=s.busy!=""
	var action=step[0]
	if active: action={"dock":"Positioning","door":"Opening door" if s.target>0 else "Closing door","cones":"Moving cones","chocks":"Moving chocks","rollers":"Rolling freight","lift":"Moving lift","bridge":"Moving bridge"}[s.busy]
	if s.assisted: action="Stop assist"
	if s.operator:
		if active: action=("Hold to resume" if s.paused_actuator else action)
		elif step[1] in ["roll","lift","bridge","dock","door","chocks","cones"]: action="Hold   /   "+action
		elif step[1]=="drive": action="Drive   /   W or S"
	var col=Color("26413f") if active else MINT
	var cx=w/2
	box(Rect2(cx-222,y-14,444,132),NAVY,15)
	var unit=mini(5,s.job)
	if step[1] in ["lock","unlock","roll"]: unit=step[2]
	if s.moving>=0: unit=s.moving
	var title="%s    /    %d KG    /    %s"%[s.IDS[unit],s.KG[unit],s.places[unit].to_upper()]
	if s.arrival and s.door<1. and s.job==0: title="GATE ARRIVAL    /    STAND 07"
	if s.job==6: title="DISPATCH    /    %d KG"%s.payload().x
	if not s.started and not s.operator and s.flight==0 and not s.custom: title="FIRST MOVE    /    PRESS E OR TAP BELOW"
	var intended=s.plan(true)
	if intended[1]=="drive" and not menu and not s.assisted and s.operator and crew.mode!=Crew.LOADER and s.busy=="":
		preload("res://lane.gd").draw(self,s,intended)
	if intended[1]=="drive":
		var gap=intended[2]-s.tug.x
		title="%s     %5.2f m     /     E FOR ASSIST"%["FORWARD" if gap>0 else "REVERSE",absf(gap)]
	if s.operator:
		if not s.started: title="OPERATOR   /   HOLD E OR THE BUTTON"
		if intended[1]=="drive":
			var gap=intended[2]-s.tug.x
			if intended.size()>3:
				var index=intended[3]
				gap=intended[2]-4.*(index+1)-s.carts[index].x
			title="%s    %5.2f m    /    SHIFT TO CREEP"%["FORWARD" if gap>0 else "REVERSE",absf(gap)]
			if intended.size()>3 and absf(gap)<.13 and s.parked():
				title=("STRAIGHTEN   /   RETRY" if touch_ui() else "STRAIGHTEN   /   R TO RETRY") if school.active else "STRAIGHTEN   /   R TO RECOVER"
	if intended[1]=="drive" and not s.can_assist() and not s.operator:
		title="OFF LANE    /    TOOLS > RECOVER OR R"
	if step[1]=="bay" and not active:
		title=s.IDS[s.job]+"    /    SELECT BAY    •    M FOR CARGO"
	if s.assisted: title="ALIGNING     /     %5.2f m remaining"%absf(s.target-s.tug.x)
	if s.manual_dock():
		var gap=absf(s.loader.y)*100.
		title="CENTER   %+.1f cm      GAP   %.1f cm"%[s.loader.x*100.,gap]
		if s.job==6: action="Hold S to withdraw" if gap<84. else "Hold E to park"
		elif absf(s.loader.x)>.035: action="A / D    Center loader"
		elif gap>6.5: action="W    Approach door"
		else: action="Hold E to dock"
	if crew.mode==Crew.PAIR:
		if crew.driving(s) and not crew.signed_off:
			title="P2    /    CHECK THE LANE BEFORE RELEASE"
			action="Clear driver"
		elif crew.driving(s): title="P1    /    "+title
		else: title="P2    /    "+title
	elif crew.mode==Crew.DRIVER and not crew.driving(s):
		action="Crew working"
		col=Color("26413f")
	elif crew.mode==Crew.LOADER and crew.driving(s):
		title="DRIVER    /    %5.2f m TO STOP"%absf(crew.goal-s.tug.x)
		action="Crew driving"
		col=Color("26413f")
	if school.active and s.collisions>0:
		title="CLEARANCE STOP    /    RETRY THE DRILL"
		action="Retry drill"
	words(Vector2(cx-201,y+16),touch_text(title),17 if tall else 16,FAINT,true)
	if step[1]=="bay" and not active and crew.mode!=Crew.DRIVER:
		for i in 3:
			button("bay"+str(i+1),Rect2(cx-207+140*i,y+31,134,74),"%d    %s"%[i+1,s.SLOTS[i]],MINT,NAVY,23)
	else:
		button("action",Rect2(cx-207,y+31,414,74),(action if active or s.manual_dock() or action in ["Crew working","Crew driving"] or (s.operator and step[1]=="drive" and action!="Clear driver") else "E    "+action),col,MINT if col!=MINT else NAVY,22)
	if active: box(Rect2(cx-202,y+98,404*s.progress,4),MINT,2)
	var right=w-208
	button("camera",Rect2(right,116,186,70),"C    "+root.views[root.view])
	if root.view==1 and not menu:
		button("rear",Rect2(right,350 if not s.started and not s.operator else 272,186,70 if tall else 54),"Look back" if touch_ui() else "Q    Look back",NAVY,MINT,18)
	button("menu",Rect2(right,194,186,70),"Back to shift" if school.active else "Close tools" if menu else "Tools")
	if school.active:
		button("reset",Rect2(22,218,206,65),"Retry",Color("243748"))
		button("lessons",Rect2(22,407 if tall else 292,206,65),"All drills",Color("243748"))
		school.coach(self,s,intended)
	var welcome=not menu and not s.started and not s.operator
	if not menu and not school.active and not s.started:
		button("rush",Rect2(22,372,206,60),"Z    Ramp Rush",NAVY,MINT,19)
	if menu or not s.started:
		button("board",Rect2(22,116,206,70) if welcome else Rect2(w/2-110,116,220,58),"F    Flight board",NAVY,MINT,18)
	if menu or not s.started or crew.mode!=Crew.SOLO:
		var station=Rect2(right-20,272,206,70) if welcome else Rect2(w/2-110,181 if menu or not s.started else 116,220,58)
		button("crew",station,"G    Crew   /   "+Crew.MODES[crew.mode],NAVY,AMBER,16)
	if not s.started and not menu:
		button("operator",Rect2(22,222 if s.operator else 194,206,70),"Use guided" if s.operator else "Try operator",NAVY,AMBER,18)
	if menu:
		button("training",Rect2(w/2-110,516,220,58),"T    Ramp school",NAVY,MINT,17)
		button("walk",Rect2(w/2-110,449,220,58),"K    Walkaround",NAVY,MINT,17)
		button("graphics",Rect2(w/2-110,382,220,58),"V    Graphics   /   "+("Eco" if root.economy else "Full"),NAVY,WHITE,16)
		button("guide",Rect2(w/2-110,315,220,58),"I    Pause & guide",NAVY,MINT,17)
		button("precision",Rect2(w/2-110,248,220,58),"J    Dock   /   "+("Manual" if s.precision else "Assist"),NAVY,WHITE,16)
		button("sun",Rect2(right,272,186,60),"N    "+("Night" if root.world.day else "Day"))
		button("audio",Rect2(right,339,186,60),"Sound   "+("off" if root.muted else "on"))
		button("reset",Rect2(right,406,186,60),"Restart")
		button("clean",Rect2(right,473,186,60),"H    Hide HUD")
		button("pad_mode",Rect2(right,540,186,60),"Use arrows" if thumb.enabled else "Use stick",NAVY,MINT,18)
		button("operator",Rect2(22,448,206,66),"Use guided" if s.operator else "Try operator",Color("293f52"),AMBER,18)
	if s.started or menu or s.operator:
		box(Rect2(22,116,206,88),NAVY)
		words(Vector2(38,150),"BRIDGE    %4.2f m"%s.bridge,18,WHITE,true)
		words(Vector2(38,185),"LIFT          %4.2f m"%s.lift,18,WHITE,true)
		if menu:
			button("bridge",Rect2(22,214,206,70),"B    Bridge",NAVY,WHITE,19)
			button("lift",Rect2(22,292,206,70),"L    Lift",NAVY,WHITE,19)
			button("recover",Rect2(22,370,206,70),"R    Recover   -50",NAVY,FAINT,18)
		if not menu and (not s.parked() or step[1]=="drive" or root.view in [1,4]):
			box(Rect2(cx-96,h-210,192,75) if tall else Rect2(22,h-274,183,59),NAVY)
			words(Vector2(cx-78,h-163) if tall else Vector2(43,h-235),"%+.1f km/h"% (s.speed*3.6),21,MINT,true)
	if s.started and not menu and not s.assisted and not s.manual_dock() and (intended[1]=="drive" or not s.parked()) and crew.mode!=Crew.LOADER:
		preload("res://bend.gd").draw(self,s)
	if s.speed_limit>0 and s.train_mass()>0 and not menu:
		var placard_y=405 if tall else 302
		box(Rect2(22,placard_y,206,54),NAVY)
		words(Vector2(36,placard_y+35),"MAX   %d km/h"%s.speed_limit,20,AMBER if absf(s.speed)*3.6>s.speed_limit else MINT,true)
	if not s.started and not menu and not s.operator and s.notice<=0:
		box(Rect2(cx-212,y-69,424,44),NAVY)
		words(Vector2(cx-192,y-39),"3 off   /   3 on     •     Drag to look around" if s.flight==0 and not s.custom else ("Custom job" if s.custom else Career.FLIGHTS[s.flight].name)+"    /    "+s.weather,19,WHITE,true)
	if crew.mode==Crew.LOADER:
		if not menu and not crew.driving(s) and s.door==1. and s.loader==Vector2.ZERO and s.job<6:
			for axis in ["bridge","lift"]:
				if s.busy!="" and s.busy!=axis: continue
				var is_bridge=axis=="bridge"
				var up=(s.bridge if is_bridge else s.lift)<s.HIGH
				if s.busy==axis: up=s.target==s.HIGH
				var label=("B    " if is_bridge else "L    ")+("Raise " if up else "Lower ")+axis
				var pad=Rect2(26 if is_bridge else w-260,h-193,234,116) if tall else Rect2(22 if is_bridge else w-228,h-106,206,86)
				button(axis,pad,label,Color("26413f") if s.busy==axis else NAVY,MINT if intended[1]==axis or s.busy==axis else WHITE,19)
	elif (tall or w>=946) and (s.started or menu or s.operator or root.view in [1,4]):
		arrows()
		button("brake",Rect2(w-270,h-133,242,108) if tall else Rect2(w-206,h-106,184,86),"Brake" if tall else "Space   Brake")
		if not menu:
			button("creep",Rect2(w-270,h-251,242,108) if tall else Rect2(w-206,h-199,184,86),"Creep" if tall else "Shift   Creep")
	if s.operator and not menu and s.notice<=0 and s.started and step[1]!="bay" and not (crew.mode==Crew.DRIVER and not crew.driving(s)) and not (crew.mode==Crew.LOADER and crew.driving(s)):
		box(Rect2(cx-223,y-68,446,45),NAVY)
		if s.manual_dock():
			words(Vector2(cx-202,y-38),touch_text("CENTER   ±3.5 cm       /       HOLD E TO LOCK"),16,AMBER,true)
		elif intended[1]=="drive":
			var off=s.tug.y-s.LANE
			var msg="LANE   %+.2f m     /     HEADING   %+.1f°"%[off,rad_to_deg(s.heading)]
			if intended.size()>3:
				var cart=intended[3]
				msg="D%d    SIDE %+.2f m     /     YAW %+.1f°"%[cart+1,s.carts[cart].y-s.LANE,rad_to_deg(s.angles[cart])]
				off=s.carts[cart].y-s.LANE
			var yaw=s.angles[intended[3]] if intended.size()>3 else s.heading
			words(Vector2(cx-202,y-38),msg,18,AMBER if absf(off)>.1 or absf(yaw)>=.05 else MINT,true)
		else:
			words(Vector2(cx-202,y-38),"OPERATOR     /     %s"%("HOLD TO MOVE" if active or step[1] in ["roll","lift","bridge","dock","door","chocks","cones"] else "TAP TO LATCH OR RELEASE"),17,AMBER,true)
	if s.notice>0:
		box(Rect2(cx-246,y-75,492,48),NAVY)
		words(Vector2(cx-229,y-44),"Keep the tug and dollies clear. Try again." if school.active and s.collisions>0 else touch_text(s.message),18,AMBER,true)
	if confirm:
		buttons.clear()
		draw_rect(Rect2(Vector2.ZERO,size),Color("020b16aa"))
		var x=cx-340
		var top=h/2-260
		box(Rect2(x,top,680,520),Color("091623fa"),20)
		words(Vector2(x+32,top+54),"Change flight?" if switching else "Restart shift?",31,MINT,true)
		words(Vector2(x+32,top+108),"The next secured pallet will replace your saved flight." if root.can_resume() and switching and selected>=0 else "This clears your current score and cargo positions.",21)
		button("yes",Rect2(x+30,top+424,296,67),"Enter    Start flight" if switching else "Enter    Restart",AMBER,NAVY)
		button("cancel",Rect2(x+354,top+424,296,67),"Esc    Keep playing",Color("203445"))

func draw_planner():
	var x=size.x*.5-476
	var y=size.y*.5-313
	var plan=root.dispatch
	var load=plan.load_vector()
	var warning=plan.problem()
	var labels=["Aircraft","Weather","Start","Deadline","Bay C","Bay B","Bay A"]
	var values=[["767-300F","AT-44"][plan.aircraft],plan.WEATHER[plan.weather],plan.START[plan.stage],plan.time_label()]
	for i in plan.choice:
		var cargo=plan.OPTIONS[i]
		values.append("%s    /    %d kg"%[cargo[0],cargo[2]])
	if tall:
		Portrait.planner(self,labels,values)
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("020b16aa"))
	box(Rect2(x,y,952,626),Color("091623fa"),22)
	words(Vector2(x+35,y+57),"Build a custom job",32,WHITE,true)
	words(Vector2(x+35,y+88),"UNRANKED     /     EX 007     /     ASSIGN FREIGHT FROM THE BACK FORWARD",15,FAINT,true)
	button("cancel",Rect2(x+765,y+24,156,59),"Esc    Back",Color("243748"))
	for i in 7:
		var yy=y+111+i*65
		var r=Rect2(x+30,yy,465,57)
		buttons["option"+str(i)]=r
		box(r,Color("17433f") if plan.selected==i else Color("142638"))
		words(Vector2(x+48,yy+36),labels[i],17,FAINT,true)
		words(Vector2(x+164,yy+36),values[i],18,WHITE,true)
		words(Vector2(x+457,yy+36),">",21,MINT,true)
	words(Vector2(x+539,y+149),"Projected payload",22,WHITE,true)
	words(Vector2(x+539,y+197),"%d / 7200 kg"%load.x,30,MINT if load.x<=7200 else AMBER,true)
	box(Rect2(x+540,y+219,367,9),Color("354653"))
	box(Rect2(x+540,y+219,367*minf(1,load.x/7200.),9),MINT if load.x<=7200 else AMBER)
	words(Vector2(x+539,y+279),"Offset    %+.2f m    /    ±0.40 m"%load.y,20,WHITE,true)
	box(Rect2(x+540,y+306,367,13),Color("714634"))
	box(Rect2(x+650,y+306,147,13),Color("28816e"))
	box(Rect2(x+720+clampf(load.y,-1.,1.)*181,y+295,6,35),WHITE)
	words(Vector2(x+540,y+355),"A    FORWARD                      AFT    C",16,FAINT,true)
	draw_multiline_string(font,Vector2(x+539,y+406),warning if warning!="" else "Load accepted. Fly this job without changing your career records.",HORIZONTAL_ALIGNMENT_LEFT,369,19,-1,AMBER if warning!="" else MINT)
	if warning=="": button("action",Rect2(x+539,y+496,368,65),"E    Start custom job",MINT,NAVY,20)
	words(Vector2(x+33,y+596),"Tap a setting to cycle options or use the arrow keys. Instruments require a 9 km/h limit.",16,FAINT)

func draw_board():
	var x=size.x*.5-474
	var y=size.y*.5-310
	var book=root.career
	draw_rect(Rect2(Vector2.ZERO,size),Color("020b1688"))
	box(Rect2(x,y,948,620),Color("091623fa"),22)
	words(Vector2(x+36,y+55),"Flight board",34,WHITE,true)
	words(Vector2(x+36,y+87),"ASTER FREIGHT     /     OPERATIONS     •     STAND 07",15,FAINT,true)
	words(Vector2(x+403,y+55),"%d / 18 stars"%book.stars(),20,AMBER,true)
	button("custom",Rect2(x+548,y+26,192,58),"P    Custom job",Color("17433f"),MINT)
	button("cancel",Rect2(x+752,y+26,163,58),"Esc    Back",Color("243748"))
	for i in Career.FLIGHTS.size():
		var f=Career.FLIGHTS[i]
		var yy=y+110+i*76
		var active=selected==i
		var available=i<=book.unlocked()
		var r=Rect2(x+28,yy,470,69)
		buttons["flight"+str(i)]=r
		box(r,Color("17433f") if active else Color("142638"))
		if active: box(Rect2(x+28,yy+10,4,49),MINT)
		words(Vector2(x+48,yy+31),f.id,18,MINT if available else FAINT,true)
		words(Vector2(x+48,yy+53),f.sky.to_upper(),13,FAINT,true)
		words(Vector2(x+154,yy+31),f.name,19,WHITE if available else FAINT,true)
		words(Vector2(x+154,yy+53),f.route,15,FAINT)
		var rank=book.records.get(f.id,[0])[0]
		words(Vector2(x+403,yy+42),"%d / 3"%rank if rank else ("Open" if available else "Locked"),16,AMBER if rank else FAINT,true)
	var f=Career.FLIGHTS[selected]
	words(Vector2(x+537,y+145),"DEPARTURE    /    "+f.id+"    /    "+("AT-44" if selected in [2,4,5] else "767-300F"),16,MINT,true)
	words(Vector2(x+536,y+193),f.route,34,WHITE,true)
	words(Vector2(x+537,y+229),"%s    /    %02d:%02d    /    %d kg"%[f.sky,f.limit/60,f.limit%60,f.mass[3]+f.mass[4]+f.mass[5]],19,FAINT,true)
	draw_multiline_string(font,Vector2(x+537,y+277),f.brief,HORIZONTAL_ALIGNMENT_LEFT,358,20,-1,WHITE)
	var record=book.records.get(f.id)
	words(Vector2(x+537,y+368),"BEST   %d pts    /    %d s"%[record[1],record[2]] if record else "NO DISPATCH ON RECORD",16,FAINT,true)
	words(Vector2(x+537,y+409),"Earn one star for each",18,WHITE,true)
	words(Vector2(x+537,y+441),"Dispatch   /   On time   /   No penalties",17,AMBER)
	if not book.saved or not root.checkpoint.saved: words(Vector2(x+537,y+477),"Local save unavailable   /   Session only",17,AMBER,true)
	if selected<=book.unlocked():
		button("action",Rect2(x+536,y+502,378,67),("E    Resume " if root.resume_selected() else "E    Start ")+f.id,MINT,NAVY,21)
	else:
		words(Vector2(x+537,y+544),"Finish "+Career.FLIGHTS[selected-1].id+" to unlock",20,FAINT,true)
	var slot=root.checkpoint.data
	if root.can_resume():
		var stage=slot[1]
		var progress=("Inbound "+str(stage)) if stage<=3 else ("Exchange "+str(stage-3)) if stage<=6 else ("Outbound "+str(stage-6))
		if root.resume_selected():
			words(Vector2(x+34,y+599),"SAVED     /     "+progress+"     /     %d s elapsed"%ceili(slot[2]*.001),17,MINT,true)
		else:
			button("resume",Rect2(x+28,y+565,470,48),"U    Resume "+Career.FLIGHTS[slot[0]].id+"    /    "+progress,Color("17433f"),MINT,17)
	else:
		words(Vector2(x+34,y+599),"Select a flight or use the arrow keys. Completed flights can be replayed.",15,FAINT)

func _input(e):
	if e is InputEventScreenTouch: touch_input=true
	if (e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton) and e.pressed and e.device!=InputEvent.DEVICE_ID_EMULATION: touch_input=false
	if e is InputEventJoypadButton and e.pressed:
		var control={JOY_BUTTON_A:"yes" if confirm else "action",JOY_BUTTON_B:"cancel",JOY_BUTTON_RIGHT_STICK:"guide",JOY_BUTTON_X:"resume" if board else ("walk" if menu else "camera"),JOY_BUTTON_Y:"training" if menu else "list",JOY_BUTTON_START:"board",JOY_BUTTON_BACK:"menu",JOY_BUTTON_LEFT_SHOULDER:"bridge",JOY_BUTTON_RIGHT_SHOULDER:"lift",JOY_BUTTON_DPAD_UP:"previous",JOY_BUTTON_DPAD_DOWN:"next",JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right"}.get(e.button_index,"")
		if not root.replay.active and root.s.finished and not (board or planner or manifest or confirm) and e.button_index==JOY_BUTTON_X: control="replay"
		if not root.replay.active and not board and not planner and not manifest and not confirm and not root.walk.active and not root.school.choosing:
			control={JOY_BUTTON_DPAD_LEFT:"bay1",JOY_BUTTON_DPAD_UP:"bay2",JOY_BUTTON_DPAD_RIGHT:"bay3",JOY_BUTTON_DPAD_DOWN:"recover"}.get(e.button_index,control)
		if root.rush.active and e.button_index==JOY_BUTTON_DPAD_UP: control="crew"
		if (root.rush.active or root.freight.active) and e.button_index==JOY_BUTTON_Y: control="freight"
		if root.school.active and not manifest and not interrupted:
			if e.button_index==JOY_BUTTON_START: control="lessons"
			if e.button_index==JOY_BUTTON_B and not root.school.choosing and not root.school.passed: return
		if control!="": root.command(control)
	if e is InputEventKey and e.pressed and not e.echo:
		# W and Z swap on AZERTY. Reserve the physical driving positions.
		var code=e.physical_keycode if e.physical_keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_Z] else e.keycode
		var key={KEY_X:"freight",KEY_Z:"rush",KEY_Y:"replay",KEY_T:"training",KEY_K:"walk",KEY_V:"graphics",KEY_U:"resume",KEY_I:"guide",KEY_J:"precision",KEY_P:"custom",KEY_LEFT:"left",KEY_RIGHT:"right",KEY_G:"crew",KEY_F:"board",KEY_UP:"previous",KEY_DOWN:"next",KEY_E:"action",KEY_C:"camera",KEY_N:"sun",KEY_B:"bridge",KEY_L:"lift",KEY_M:"list",KEY_R:"recover",KEY_BACKSPACE:"reset",KEY_ESCAPE:"cancel",KEY_ENTER:"yes" if confirm else "action",KEY_H:"clean",KEY_TAB:"menu",KEY_O:"operator",KEY_1:"bay1",KEY_2:"bay2",KEY_3:"bay3"}.get(code,"")
		if key!="": root.command(key)
	if (guide or interrupted) and (e is InputEventMouseMotion or e is InputEventScreenDrag): return
	if e is InputEventMouseButton or e is InputEventScreenTouch:
		var mouse=e is InputEventMouseButton
		if e.device==InputEvent.DEVICE_ID_EMULATION: return
		var id=-1 if mouse else e.index
		if mouse and e.button_index!=MOUSE_BUTTON_LEFT:
			if guide or interrupted or root.walk.active: return
			if e.pressed: root.zoom=clampf(root.zoom+(.1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -.1),.55,2)
			return
		if e.pressed:
			for k in buttons:
				if buttons[k].has_point(e.position):
					if k=="scrub":
						if holds.values().has(k): return
						holds[id]=k
						root.replay.scrub(self,e.position.x)
						return
					if k=="stick":
						if holds.values().has("stick"): return
						thumb.move(e.position)
					holds[id]=k
					root.command(k)
					return
			drag[id]=e.position
		else:
			if clean and drag.has(id) and drag[id].distance_to(e.position)<10: root.command("clean")
			holds.erase(id)
			drag.erase(id)
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		var id=-1 if e is InputEventMouseMotion else e.index
		# Browsers may miss a release outside the canvas.
		if e is InputEventMouseMotion and not (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
			holds.erase(id)
			drag.erase(id)
			return
		if holds.get(id,"")=="scrub":
			root.replay.scrub(self,e.position.x)
			return
		if holds.get(id,"")=="stick":
			thumb.move(e.position)
			return
		if drag.has(id):
			if root.walk.active:
				root.walk.look(e.relative*.004)
				return
			root.orbit-=e.relative.x*.006
			root.pitch=clampf(root.pitch+e.relative.y*.004,-.36,.76)


func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		holds.clear()
		drag.clear()
		if root!=null and root.replay.active:
			if pause_on_focus_loss: root.replay.paused=true
			return
		if not pause_on_focus_loss or root==null or guide or manifest or confirm or board or planner: return
		if (root.freight.active and root.freight.finished()) or (root.rush.active and root.rush.done()) or root.walk.active or root.school.choosing or root.school.passed: return
		if not root.s.started or root.s.finished: return
		pause_run()

func pause_run():
	interrupted=true
	holds.clear()
	drag.clear()
	buttons.clear()
	root.sound.update(root.s,true)
	queue_redraw()

func arrows():
	if thumb.enabled and not root.walk.active and not root.s.manual_dock():
		thumb.draw(self)
		return
	var h=size.y
	for j in 4:
		var key=["a","d","w","s"][j]
		var rect=Rect2(28+(j%2)*122,h-133-floor(j/2)*118,112,108) if tall else Rect2(23+(j%2)*94,h-106-floor(j/2)*93,87,86)
		button(key,rect,"")
		var dir=[Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN][j]
		var tip=rect.get_center()+dir*13
		var edge=rect.get_center()-dir*10
		draw_colored_polygon([tip,edge+dir.orthogonal()*14,edge-dir.orthogonal()*14],NAVY if holds.values().has(key) else WHITE)
