extends RefCounted

# This side challenge borrows the relay's actual bridge, feed and restraints.
# Only a finished lock can add points. The original delivery stays bankable.
const PAY=[200,300,400]
const LIMIT=[5.,5.5,6.]
var active=false
var used=false
var started=false
var seconds=0.
var overshot=false
var impact=false
var paid=0
var error=0.

func reset():
	active=false
	used=false
	started=false
	seconds=0.
	overshot=false
	impact=false
	paid=0
	error=0.

func available(c):
	return not used and (c.state==c.OFFER or (c.state==c.BANKED and c.index==2))

func begin(g,f):
	var r=f.relay
	if not available(r.chain): return
	active=true
	used=true
	g.hud.holds.clear()
	g.hud.buttons.clear()
	g.hud.drag.clear()
	r.begin_index(g,f)
	g.hud.queue_redraw()

func value(i):
	if impact or seconds>LIMIT[i]: return 0
	return PAY[i]>>1 if overshot else PAY[i]

func observe(f,dt,force):
	if force!=0.: started=true
	if started: seconds+=dt
	if f.travel>f.distance+f.limit_m(): overshot=true
	if f.impact_time>0.: impact=true

func finish(g,f):
	if not active: return
	var c=f.relay.chain
	active=false
	paid=value(c.index)
	error=absf(f.travel-f.distance)
	c.pot+=paid
	c.earnings+=paid
	c.earned[c.index]+=paid
	# Heavy haul banked its drive on arrival. Add only the new delta.
	if c.state==c.BANKED:
		c.bank+=paid
		c.best=maxi(c.best,c.pot)
	g.hud.holds.clear()
	g.hud.buttons.clear()
	f.cue(g,"clear" if paid else "click",1.28 if paid else .78)

func status(i):
	if impact: return "Hard stop"
	if seconds>LIMIT[i]: return "Time up"
	if overshot: return "Recovered" if not active else "Half bonus"
	return "Locked" if not active else "On target"

func draw(h,s,r,f):
	var w=h.size.x
	var x=w*.5
	var b=h.size.y
	var i=f.job
	var left=maxf(0.,LIMIT[i]-seconds)
	var tint=h.AMBER if overshot or impact or left<1. else h.MINT
	h.box(Rect2(22,20,317,94),h.NAVY)
	h.words(Vector2(40,54),"DECK 08    /    "+("OPTICS" if r.chain.optics else f.NAMES[i].to_upper()),17,h.MINT,true)
	h.words(Vector2(40,92),"%d kg   /   ±%.1f cm"%[s.KG[0],100*f.limit_m()],21,h.WHITE,true)
	h.box(Rect2(w-339,20,317,94),h.NAVY)
	h.words(Vector2(w-317,53),"BONUS    +%d     /     %.1f s"%[value(i),left],20,tint,true)
	h.box(Rect2(w-316,75,268,10),Color("31455a"),4)
	if left>0: h.box(Rect2(w-316,75,268*left/LIMIT[i],10),tint,4)
	h.button("menu",Rect2(22,130,180,58),"Pause")
	h.button("board",Rect2(w-236,130,214,58),"F    Bank & exit")
	var bounds=r.guide_rect(h)
	h.box(bounds,h.NAVY)
	var label="Aligning dolly 1"
	var info="The timer starts when you move the rollers."
	if r.leg==r.FEED:
		f.target(h,s)
		h.button("w",Rect2(22,b-198,185,82),"W    Feed",Color("204563"))
		h.button("s",Rect2(22,b-107,185,82),"S    Reverse",Color("204563"))
		h.button("creep",Rect2(w-207,b-198,185,82),"Shift   Fine",Color("1c3544"),h.MINT)
		h.button("brake",Rect2(w-207,b-107,185,82),"Space   Brake")
		var gap=f.travel-f.distance
		var stop=f.forecast(s)
		label="Feed toward the green mark"
		if r.release: label="Release the controls"
		elif absf(stop)<=f.limit_m(): label="BRAKE NOW"
		elif stop<0. and stop>-.75 and f.velocity>0.: label="Ease off   /   Hold Fine"
		elif stop>0.: label="Brake, then reverse" if f.velocity>0 else "Reverse toward center"
		if started:
			info="Overshoot halves the bonus. Hard stops lose it."
			if overshot: info="Half bonus left. Use Fine to roll back."
			if value(i)==0: info=status(i)+". Finish the lock or bank and exit."
		f.gauge(h,x,bounds.position.y+121,"STOP",gap,stop,f.limit_m(),false,"Feed","Back")
	h.draw_string(h.bold,Vector2(x-250,bounds.position.y+39),label,HORIZONTAL_ALIGNMENT_CENTER,500,22,tint)
	h.draw_string(h.font,Vector2(x-252,bounds.position.y+76),info,HORIZONTAL_ALIGNMENT_CENTER,504,18,h.WHITE)
