extends RefCounted

# Session only. Each run owns its samples. Sections never enter this recorder.
const INK=Color("c1a4ff")
var enabled=true
var best={}
var reference={}
var points=[]
var step=.05
var split=-1.
var braking=false
var mark=null
var new_best=false
var total=0.

func begin():
	reference=best
	points=[]
	step=.05
	split=-1.
	braking=false
	mark=null
	new_best=false
	total=0.

func record(s,dt,prior,velocity,brake):
	if points.is_empty(): points.append(Vector3(prior.x,prior.y,0.))
	if split<0. and prior.x<17. and s.tug.x>=17.:
		split=s.elapsed-dt+dt*inverse_lerp(prior.x,s.tug.x,17.)
	if brake and not braking and prior.x>=17. and velocity>0.:
		mark=prior
	braking=brake
	if s.elapsed-points.back().z>=step-.00001:
		if points.size()>=512:
			points=points.slice(0,512,2)
			step*=2.
		points.append(Vector3(s.tug.x,s.tug.y,s.elapsed))

func finish(s,clean):
	total=s.elapsed
	if not clean or split<0. or (not best.is_empty() and total>=best.total): return
	if points.back().z<total: points.append(Vector3(s.tug.x,s.tug.y,total))
	best={"total":total,"split":split,"mark":mark,"points":points}
	new_best=true

func position_at(seconds):
	var path=reference.points
	var lo=0
	var hi=path.size()-1
	while hi-lo>1:
		var mid=(lo+hi)>>1
		if path[mid].z<=seconds: lo=mid
		else: hi=mid
	var a=path[lo]
	var b=path[hi]
	var p=a.lerp(b,clampf(inverse_lerp(a.z,b.z,seconds),0.,1.))
	return Vector2(p.x,p.y)

func diagram(h,s,origin,scale_m):
	if not enabled or reference.is_empty(): return
	var p=origin+position_at(s.elapsed)*scale_m
	var center=Vector2(h.size.x*.5,309 if h.tall else 74)
	var area=Rect2(center-Vector2(201,36),Vector2(402,72))
	if area.has_point(p):
		h.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-11),p+Vector2(-8,-23),p+Vector2(8,-23)]),INK)
	if reference.mark!=null:
		var q=origin+reference.mark*scale_m
		if area.has_point(q):
			h.draw_line(q+Vector2(0,-13),q+Vector2(0,13),INK,3.)

func live(h,s):
	var x=h.size.x-324
	h.box(Rect2(x,20,302,86),h.NAVY)
	h.button("bay1",Rect2(h.size.x-246,436 if h.tall else 252,224,56),("" if h.touch_ui() else "1    ")+("Hide pace" if enabled else "Show pace"),Color("332854"),INK,18)
	if not enabled:
		h.words(Vector2(x+19,54),"FULL PRACTICE",18,h.MINT,true)
		h.words(Vector2(x+19,87),"Comparison hidden",18,h.WHITE)
		return
	var a="TIME   %.2f s"%s.elapsed
	var b="Set a clean time"
	if split>=0.: b="Gate   %.2f s"%split
	if not reference.is_empty():
		a="Best   %.2f s"%reference.total
		b="Triangle   /   Best tug"
		if split>=0.:
			a="Gate   %+.2f s"%(split-reference.split)
			b="No brake on best"
			if reference.mark!=null:
				var gap=reference.mark.x-s.tug.x
				b="Best brake   %.1f m %s"%[absf(gap),"ahead" if gap>=0 else "past"]
	h.words(Vector2(x+18,54),a,19,INK,true)
	h.words(Vector2(x+18,86),b,17,h.WHITE,true)

func report(h,x,y,clean):
	var title="Full drive   %.2f s"%total if clean else "Incomplete drive"
	if new_best: title="Session best   %.2f s"%total
	if clean and not reference.is_empty(): title+="      %+.2f s vs best"%(total-reference.total)
	h.words(Vector2(x,y),title,20,INK,true)
	var gate="Gate missed" if split<0 else "Gate %.2f s"%split
	if split>=0 and not reference.is_empty(): gate+=" (%+.2f s)"%(split-reference.split)
	var stop="No forward brake"
	if mark!=null:
		stop="Brake %.1f m from dock"%absf(36.-mark.x)
		if not reference.is_empty() and reference.mark!=null:
			var gap=mark.x-reference.mark.x
			stop="Brake %.1f m %s"%[absf(gap),"earlier" if gap<0 else "later"]
	h.words(Vector2(x,y+29),gate+"    /    "+stop,18,h.WHITE)
