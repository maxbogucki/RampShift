extends RefCounted
# The sheet reads the live shift while time is paused. Selecting freight
# changes only the inspection row, never the current transfer or bay.
const BASE=Color("0b1927fc")
const ROW=Color("14293a")
const EDGE=Color("31495c")
const CHOSEN=Color("214354")
const PACKAGE=["Boxed freight","Transit cases","Insulated load"]
var selected=0

func focus(s):
	if s.moving>=0: return s.moving
	var task=s.plan(true)
	if task[1] in ["roll","unlock","lock","bay"]: return task[2]
	if s.job==3 and s.collected<3: return s.collected
	return mini(s.job,5)

func choose(k):
	if k in ["previous","left"]: selected=posmod(selected-1,6)
	elif k in ["next","right"]: selected=(selected+1)%6
	elif k.begins_with("unit") and k.length()==5 and k.right(1) in ["0","1","2","3","4","5"]: selected=int(k.right(1))
	else: return false
	return true

func location(s,i,place):
	match place:
		"cart": return "Dolly %d"%(i%3+1)
		"rack": return "Rack %d"%(i%3+1)
		"store": return "Store %d"%(i%3+1)
		"air": return "Bay "+s.SLOTS[s.BAYS[i]-1]
	return place.capitalize()

func route(s,i):
	if s.moving==i: return location(s,i,s.places[i])+" to "+location(s,i,s.destination)
	if i<3: return "Bay %s to Store %d"%[s.SLOTS[i],i+1]
	return "Rack %d to Bay %s"%[i-2,s.SLOTS[s.BAYS[i]-1]]

func occupancy(s):
	var bays=[-1,-1,-1]
	for i in 6:
		if s.places[i]=="air": bays[s.BAYS[i]-1]=i
	return bays

func draw(h):
	var s=h.root.s
	var tall=h.tall
	var extent=Vector2(716,1110) if tall else Vector2(1136,632)
	var origin=(h.size-extent)*.5
	h.draw_rect(Rect2(Vector2.ZERO,h.size),Color("020912b8"))
	h.box(Rect2(origin,extent),BASE,22)
	var a=origin+Vector2(30,0)
	var span=extent.x-60
	h.words(a+Vector2(0,51),"Cargo manifest",33,h.WHITE,true)
	var flight="EX 007" if s.custom else h.Career.FLIGHTS[s.flight].id
	h.words(a+Vector2(1,82),flight+"    /    "+("AT-44" if s.atlas else "767-300F")+"    /    STAND 07",17,h.MINT,true)
	h.button("list",Rect2(a+Vector2(span-194,24),Vector2(194,60)),"Back to results" if s.finished else "Back to ramp",CHOSEN,h.WHITE,19)
	h.draw_line(a+Vector2(0,104),a+Vector2(span,104),EDGE,1)
	var width=656 if tall else 612
	var xs=[18,148,267,349,508] if not tall else [19,157,283,366,539]
	for j in 5: h.words(a+Vector2(xs[j],140),["UNIT","MASS","BAY","LOCATION","LATCH"][j],17,h.FAINT,true)
	for i in 6:
		var yy=156+i*(73 if tall else 56)+(8 if i>=3 else 0)
		var rect=Rect2(a+Vector2(0,yy),Vector2(width,68 if tall else 51))
		h.buttons["unit"+str(i)]=rect
		var color=h.AMBER if i<3 else h.MINT
		h.box(rect,CHOSEN if i==selected else ROW,8)
		if i==selected: h.box(Rect2(rect.position+Vector2(0,8),Vector2(5,rect.size.y-16)),color,2)
		var values=[s.IDS[i],"%d kg"%s.KG[i],s.SLOTS[s.BAYS[i]-1],"Moving" if i==s.moving else location(s,i,s.places[i]),"Set" if s.locks[i] else "Open"]
		var inks=[color,h.WHITE,h.WHITE,h.WHITE,h.MINT if s.locks[i] else h.AMBER]
		for j in 5:
			h.words(rect.position+Vector2(xs[j],rect.size.y*.5+(8 if tall else 7)),values[j],23 if tall else 20,inks[j],j==0 or j==4)
	var y=617 if tall else 518
	var tint=h.AMBER if selected<3 else h.MINT
	h.words(a+Vector2(0,y+19),("INBOUND" if selected<3 else "OUTBOUND")+"    /    "+s.IDS[selected],20,tint,true)
	h.words(a+Vector2(0,y+51),PACKAGE[s.packs[selected]]+"     •     "+route(s,selected),22,h.WHITE,true)
	h.words(a+Vector2(0,y+86),"Select a unit to inspect its route." if h.touch_ui() else "Up / Down    Inspect freight      /      M    Close",18,h.FAINT)
	var pos=a+(Vector2(0,731) if tall else Vector2(650,124))
	var w=656 if tall else 426
	h.box(Rect2(pos,Vector2(w,351 if tall else 478)),ROW,16)
	var q=pos+Vector2(20,0)
	var inner=w-40
	var load=s.payload()
	var out=s.payload(true)
	h.words(q+Vector2(0,34),"ON BOARD",17,h.FAINT,true)
	h.draw_string(h.bold,q+Vector2(0,36),"%d / 7200 kg"%load.x,HORIZONTAL_ALIGNMENT_RIGHT,inner,21,h.WHITE)
	var bays=occupancy(s)
	var bw=(inner-16)/3.
	for i in 3:
		var n=bays[i]
		var start=q+Vector2((bw+8)*i,55)
		var color=h.FAINT if n<0 else h.AMBER if n<3 else h.MINT
		h.box(Rect2(start,Vector2(bw,83)),BASE,8)
		h.box(Rect2(start+Vector2(9,7),Vector2(bw-18,4)),color,2)
		h.draw_string(h.bold,start+Vector2(0,39),"BAY "+s.SLOTS[i],HORIZONTAL_ALIGNMENT_CENTER,bw,17,color)
		h.draw_string(h.font,start+Vector2(0,67),"Empty" if n<0 else s.IDS[n],HORIZONTAL_ALIGNMENT_CENTER,bw,20,h.WHITE)
	var balance=load.x>0 and absf(load.y)<=.4
	h.words(q+Vector2(0,175),"OFFSET",17,h.FAINT,true)
	h.draw_string(h.bold,q+Vector2(0,175),"%+.2f m"%load.y if load.x else "Empty",HORIZONTAL_ALIGNMENT_RIGHT,inner,20,h.MINT if balance else h.AMBER if load.x else h.FAINT)
	var bar=q+Vector2(0,199)
	h.box(Rect2(bar,Vector2(inner,10)),EDGE,4)
	h.box(Rect2(bar+Vector2(inner*.5-inner*.4/5.2,0),Vector2(inner*.8/5.2,10)),h.MINT,3)
	if load.x: h.box(Rect2(bar+Vector2(inner*(.5+clampf(load.y,-2.6,2.6)/5.2)-2,-7),Vector2(4,24)),h.WHITE if balance else h.AMBER,2)
	h.words(q+Vector2(0,240),"FWD",16,h.FAINT,true)
	h.draw_string(h.bold,q+Vector2(0,240),"±0.40 m at dispatch",HORIZONTAL_ALIGNMENT_CENTER,inner,16,h.MINT)
	h.draw_string(h.bold,q+Vector2(0,240),"AFT",HORIZONTAL_ALIGNMENT_RIGHT,inner,16,h.FAINT)
	h.draw_line(q+Vector2(0,259),q+Vector2(inner,259),EDGE,1)
	h.words(q+Vector2(0,290),"PLANNED DEPARTURE",16,h.FAINT,true)
	h.words(q+Vector2(0,327),"%d kg     /     %+.2f m"%[out.x,out.y],25,h.WHITE,true)
	if not tall:
		h.draw_line(q+Vector2(0,351),q+Vector2(inner,351),EDGE,1)
		h.words(q+Vector2(0,387),"SHIFT     /     %d s     /     %s"%[s.report_seconds(),"Overtime" if s.elapsed>s.LIMIT else "On time"],17,h.FAINT,true)
		h.words(q+Vector2(0,432),"%d pts     •     %d contacts"%[s.score(),s.collisions],22,h.WHITE,true)
