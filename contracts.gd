extends RefCounted

# One session-only ledger. No references to the career, saves or live shift.
enum { OFF, DRIVE, OFFER, BANKED, LOST, LESSON }
var drill=preload("res://stress_drill.gd").new()
var learning=false
var optics=false
const OPTICS_MASS=1250
const PREMIUM=250
const STRESS_LIMIT=.30
var bonus=preload("res://roller_bonus.gd").new()
var sweep=preload("res://sweep.gd").new()
const PAY=[300,600,1100]
const RULE=["Stop within 10 s","Peak stress below 45%","Rain   /   Stop within 0.40 m"]
const TIPS=["Follow the bend. Brake in green.","Avoid boost in turns. Ease off early.","Wet pavement. Brake earlier."]
var diversion=preload("res://diversion.gd").new()
var state=OFF
var index=0
var pot=0
var bank=0
var best=0
var earned=[0,0,0]
var earnings=0
var loss=0
var note=""
var saved_job=0
var saved_coach

func open(g,f):
	saved_job=f.job
	saved_coach=f.relay.coach
	f.relay.coach=preload("res://dock_coach.gd").new()
	start(g,f,0)

func start(g,f,i,choice=0):
	index=i
	drill.begin()
	if i!=0 or learning: optics=false
	bonus.reset()
	sweep.clear()
	if choice!=2 or i!=0: learning=false
	if i==0:
		pot=0
		earned.fill(0)
	state=DRIVE
	earnings=0
	loss=0
	note=""
	f.job=i
	f.retry(g)
	if f.relay.scene: diversion.configure(g.world,f.relay.scene,choice)
	f.practice_bend(g)

func cash():
	if state!=OFFER: return
	bank+=pot
	best=maxi(best,pot)
	state=BANKED

func close(f):
	cash()
	drill.reset()
	bonus.reset()
	optics=false
	learning=false
	sweep.clear()
	diversion.configure(null,null,0)
	f.job=saved_job
	f.relay.coach=saved_coach
	saved_coach=null
	state=OFF
	pot=0

func expired(s,r):
	if state!=DRIVE or learning: return ""
	if optics and r.peak_stress>=STRESS_LIMIT:
		if drill.cause=="Turn": return "Optics shifted. Release boost before turning."
		return "Optics shifted. Ease off boost before braking."
	if drill.active: return ""
	if index==0 and s.elapsed>limit_seconds()+.000001: return "Express late. Finish within %d seconds."%limit_seconds()
	if index==1 and r.peak_stress>=.45: return "Glass cracked. Stay below 45% stress."
	return ""

func limit_seconds():
	return diversion.LIMIT[diversion.route]

func base_pay():
	return PAY[index]+diversion.BONUS[diversion.route]+(PREMIUM if optics else 0)

func heavy():
	return state==DRIVE and index==2

func in_box(coach):
	return coach.in_box() and (not heavy() or coach.offset.length()<=.40)

func settle(g,f):
	if state!=DRIVE: return
	var r=f.relay
	var c=r.coach
	if learning or drill.active:
		if drill.active and drill.anchor.is_empty(): drill.pace.finish(g.s,c.clean)
		state=LESSON
		note=c.feedback
		return
	if not c.clean: note=c.feedback
	elif index==2 and c.offset.length()>.40: note="Heavy haul needs a stop within 0.40 m."
	if note!="":
		state=LOST
		loss=pot
		pot=0
		return
	earnings=base_pay()+(100 if c.offset.length()<.18 else 0)
	earned[index]=earnings
	pot+=earnings
	state=OFFER
	if index==2: cash()

func command(g,f,k):
	if bonus.active:
		if k in ["menu","cancel","audio","graphics"]: return false
		if k not in ["board","rush","freight","lessons"]: return true
	if k=="lift" and bonus.available(self):
		bonus.begin(g,f)
		return true
	if k in ["board","rush","freight","lessons"] or (state!=DRIVE and k in ["cancel","menu"]):
		close(f)
		return false
	if k in ["audio","graphics"]: return false
	if drill.active:
		if k in ["camera","menu","cancel"]: return false
		if k=="lift":
			drill.reset()
			start(g,f,0)
		elif k=="bay1" and state==DRIVE and drill.anchor.is_empty(): drill.pace.enabled=not drill.pace.enabled
		elif k=="bridge": drill.launch(g,f,false)
		elif k=="recover": drill.launch(g,f,true,state==DRIVE or drill.rewind.is_empty())
		return true
	if k=="lift" and index==0 and diversion.route==0 and ((state==DRIVE and f.relay.waiting) or (state==LOST and optics)):
		drill.launch(g,f,state==LOST)
		return true
	if index==0 and diversion.route==2 and k=="lift" and (state==LESSON or (state==DRIVE and f.relay.waiting)):
		learning=not learning
		start(g,f,0,2)
		return true
	if state==LESSON:
		if k=="recover": start(g,f,0,2)
		return true
	if state==DRIVE:
		if k in ["cancel","menu","camera"]: return false
		if k=="bridge" and index==0 and f.relay.waiting and not learning:
			optics=not optics
			start(g,f,0,diversion.route)
			f.cue(g,"click",1.3 if optics else .9)
		if k=="recover" and index==0: start(g,f,0,diversion.route)
		if f.relay.waiting and k in ["bay1","bay2","bay3"]:
			start(g,f,index,["bay1","bay2","bay3"].find(k))
	elif state==OFFER:
		if k=="action":
			cash()
			f.cue(g,"clear",1.35)
		elif k=="bridge": start(g,f,index+1)
	elif k=="recover":
		if state!=LOST: optics=false
		start(g,f,0,diversion.route if state==LOST and index==0 else 0)
	return true

func draw(h,s,r,f):
	if bonus.active:
		bonus.draw(h,s,r,f)
		return
	if drill.active and state==LESSON:
		drill.result(h,r)
		return
	var w=h.size.x
	var x=w*.5
	h.box(Rect2(22,20,302,86),h.NAVY)
	h.words(Vector2(41,52),"SHORTCUT    /    PRACTICE" if learning else "CONTRACTS     /     %d OF 3"%(index+1),17,h.MINT,true)
	h.words(Vector2(41,86),("Optics" if optics else f.NAMES[index])+"   /   %d kg"%s.KG[0],20,h.WHITE,true)
	h.box(Rect2(w-324,20,302,86),h.NAVY)
	h.words(Vector2(w-303,53),"BANK    %d"%bank,20,h.WHITE,true)
	h.words(Vector2(w-303,86),"AT RISK    %d"%(pot if state in [DRIVE,OFFER] else 0),18,h.AMBER,true)
	if drill.active:
		h.box(Rect2(22,20,302,86),h.NAVY)
		h.words(Vector2(41,52),"OPTICS    /    PRACTICE",18,h.MINT,true)
		h.words(Vector2(41,86),"No points   /   No deadline",18,h.WHITE,true)
		if drill.anchor.is_empty(): drill.pace.live(h,s)
		h.button("lift",Rect2(w-246,186,224,56),"L    Scored run")
		h.button("bridge",Rect2(22,436 if h.tall else 252,196,56),"B    Full practice",h.NAVY,h.WHITE,17)
		if r.waiting: h.button("board",Rect2(22,186,196,56),"F    Career")
		h.box(Rect2(x-180,378 if h.tall else 141,360,42),h.NAVY)
		h.draw_string(h.bold,Vector2(x-180,406 if h.tall else 169),"PEAK   %d%%   /   LIMIT   30%%"%floori(r.peak_stress*100),HORIZONTAL_ALIGNMENT_CENTER,360,18,h.AMBER)
		return
	if state==DRIVE:
		var status="Rain   /   40 cm target"
		if index==0: status="%.1f s left"%maxf(0.,limit_seconds()-s.elapsed) if s.elapsed<=limit_seconds() else "Late"
		if optics: status="%.1fs   /   %d%% of 30%%"%[maxf(0.,limit_seconds()-s.elapsed),floori(r.peak_stress*100)]
		if learning: status="Half speed  /  No clock"
		if index==1: status="Peak   %d%%  /  45%%"%floori(r.peak_stress*100)
		h.box(Rect2(w-246,186,224,56),h.NAVY)
		h.words(Vector2(w-232,222),status,17,h.AMBER,true)
		if r.waiting:
			if not learning: diversion.selection(h)
			if index==0 and diversion.route==0:
				h.button("lift",Rect2(x-148,506 if h.tall else 262,296,57),"L    Optics practice",Color("204563"),h.WHITE,18)
			if index==0 and diversion.route==2:
				h.button("lift",Rect2(x-148,506 if h.tall else 262,296,57),"L    Start scored run" if learning else "L    Half-speed practice",Color("204563"),h.WHITE,18)
			if index==0: h.button("board",Rect2(22,186,196,56),"F    Career")
		if learning:
			h.box(Rect2(x-165,378 if h.tall else 141,330,42),h.NAVY,6)
			h.draw_string(h.bold,Vector2(x-165,406 if h.tall else 169),"PRACTICE   /   NO POINTS",HORIZONTAL_ALIGNMENT_CENTER,330,18,h.MINT)
			return
		if index==0 and r.waiting:
			var swap="B    Switch to Express   /   Standard limits" if optics else "B    Take Optics   +%d   /   Under 30%% stress"%PREMIUM
			h.button("bridge",Rect2(x-255,374 if h.tall else 133,510,52),swap,Color("204563"),h.WHITE if optics else h.AMBER,18)
			return
		var left=x-199
		var y0=378 if h.tall else 141
		for i in 3:
			var tint=h.MINT if i<index else h.AMBER if i==index else h.FAINT
			h.box(Rect2(left+i*135,y0,128,42),h.NAVY,6)
			h.draw_string(h.bold,Vector2(left+i*135,y0+28),("+" if i>=index else "OK  ")+str(earned[i] if i<index else base_pay() if i==index else PAY[i]),HORIZONTAL_ALIGNMENT_CENTER,128,17,tint)
		return
	var rehearse=state==LOST and optics and diversion.route==0
	var extra=80 if bonus.available(self) or rehearse else 0
	var y=h.size.y*.5-220-extra*.5
	h.box(Rect2(x-318,y,636,440+extra),h.NAVY,18)
	if state==LESSON:
		h.words(Vector2(x-284,y+55),"SHORTCUT    /    PRACTICE",20,h.MINT,true)
		h.words(Vector2(x-284,y+116),"Clean delivery" if r.coach.clean else "Try the bend again",32,h.WHITE,true)
		h.words(Vector2(x-284,y+168),note,19,h.AMBER,true)
		h.words(Vector2(x-284,y+213),"Half speed     /     No points or records",18,h.FAINT)
		h.button("recover",Rect2(x-284,y+267,276,74),"R    Practice again",h.MINT,h.NAVY)
		h.button("lift",Rect2(x+8,y+267,276,74),"L    Start scored run")
		h.button("board",Rect2(x-284,y+355,568,58),"F    Career")
		return
	var tint=h.AMBER if state==LOST else h.MINT
	var title="CONTRACT CLEAR" if state==OFFER else ("RUN LOST" if state==LOST else ("ALL THREE BANKED" if index==2 else "CASHED OUT"))
	h.words(Vector2(x-284,y+49),title,23,tint,true)
	h.words(Vector2(x-284,y+109),("%d pts lost"%loss if loss else "No payout") if state==LOST else "%d pts"%pot,38,h.WHITE,true)
	if bonus.used:
		h.words(Vector2(x+54,y+105),"Rollers   +%d"%bonus.paid,19,h.MINT,true)
	elif state!=LOST: h.words(Vector2(x+70,y+105),"+%d precise"%earnings if earnings>base_pay() else "+%d this leg"%earnings,19,h.MINT,true)
	var stats="%.2f s     /     %.2f m off center     /     %d%% stress"%[s.elapsed,r.coach.offset.length(),floori(r.peak_stress*100)]
	if rehearse and drill.peak>0: stats=drill.summary()
	if bonus.used:
		stats="%s    /    %.1f cm off    /    %.2f s    /    +%d this leg"%[bonus.status(index),bonus.error*100.,bonus.seconds,earnings]
	h.words(Vector2(x-284,y+151),stats,18,h.FAINT)
	if rehearse:
		h.button("lift",Rect2(x-284,y+169,568,62),"L    Rehearse peak" if drill.peak>0 else "L    Optics practice",Color("204563"))
		y+=extra
	elif extra:
		h.button("lift",Rect2(x-284,y+169,568,62),"L    Roller bonus   +%d     /     %.1f s"%[bonus.PAY[index],bonus.LIMIT[index]],Color("204563"),h.WHITE,19)
		y+=extra
	if state==OFFER:
		h.words(Vector2(x-284,y+201),"Risk %d for %s    +%d"%[pot,f.NAMES[index+1],PAY[index+1]],23,h.AMBER,true)
		h.words(Vector2(x-284,y+237),RULE[index+1]+"    /    Miss loses the pot",18,h.WHITE)
		h.button("action",Rect2(x-284,y+267,276,74),"E    Bank %d"%pot,h.MINT,h.NAVY,21)
		h.button("bridge",Rect2(x+8,y+267,276,74),"B    Risk it",h.AMBER,h.NAVY,21)
	else:
		h.words(Vector2(x-284,y+201),note if state==LOST else "Best cash-out    %d pts"%best,21,tint,true)
		h.words(Vector2(x-284,y+237),"Bank protected    /    %d pts this session"%bank,18,h.WHITE)
		h.button("recover",Rect2(x-284,y+267,568,74),"R    Retry route" if state==LOST and index==0 and (diversion.route or optics) else "R    New run",h.MINT,h.NAVY,21)
	h.button("rush",Rect2(x-284,y+355,276,58),"Z    Ramp Rush")
	h.button("board",Rect2(x+8,y+355,276,58),"F    Career")
