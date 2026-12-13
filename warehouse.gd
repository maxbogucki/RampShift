extends RefCounted
# One bay receives an inbound unit and sends its replacement back on the
# same dolly. Read physical locations, including unlocked freight, on seek.
const STANDBY=0
const INBOUND=1
const OUTBOUND=2
const COMPLETE=3
const COLORS=["607789","ffac38+","69dcff+","56f6b3+"]
var labels=[]
var lamps=[]
var last=[]
var world
var previous=[]

func build(w):
	world=w
	for i in 3:
		var x=-26.-4.*i
		var panel=w.group(w,Vector3(x,3.98,17.69))
		w.shape(panel,Vector3.ZERO,Vector3(3.45,.78,.14),w.BLACK)
		w.shape(panel,Vector3(0,0,-.074),Vector3(3.34,.673,.02),w.INK)
		var sign=w.label(panel,"",Vector3(0,0,-.093),.309,w.WHITE,PI)
		sign.shaded=false
		sign.visibility_range_end=49.
		labels.append(sign)
		var pair=[]
		for side in [-1,1]:
			# A rub rail on each column and a recessed strip in the fascia.
			w.shape(panel,Vector3(1.51*side,0,-.095),Vector3(.138,.558,.022),w.DARK)
			pair.append(w.shape(w.group(panel),Vector3(1.51*side,0,-.11),Vector3(.083,.52,.014),w.BLACK))
		lamps.append(pair)
		w.batch_rigid(panel,pair)
		last.append(-1)
		var trim=w.group(w,Vector3(x,0.,0.))
		for z in [8.,16.]:
			for side in [-1,1]:
				var post=Vector3(1.62*side,.305,z)
				w.shape(trim,post,Vector3(.16,.61,2.58),w.STEEL)
				for end in [-1,1]:
					var foot=post+Vector3(0,0,1.17*end)
					w.shape(trim,foot,Vector3(.199,.515,.165),w.AMBER)
					w.shape(trim,foot+Vector3.DOWN*.264,Vector3(.267,.071,.242),w.DARK)
				for j in 8:
					w.shape(trim,Vector3(side*1.71,.318,z-.84+.24*j),Vector3(.04,.187,.105),w.DARK)
			for end in [-1,1]:
				for j in 11:
					var marker=Vector3((j-5)*.268,.677,z+end*1.431)
					w.shape(trim,marker,Vector3(.135,.115,.024),w.BLACK).rotation.z=-.44
			for side in [-1,1]:
				var line=Vector3(1.845*side,.014,z)
				w.shape(trim,line,Vector3(.068,.014,2.77),w.AMBER)
		w.batch_rigid(trim)

func status(s,i):
	if i<s.collected: return COMPLETE
	if s.job<3 or i!=s.collected: return STANDBY
	if s.places[i]=="store" and s.locks[i]: return OUTBOUND
	return INBOUND

func sync(s):
	var current=[s.job,s.collected,s.moving,s.places,s.locks,s.IDS]
	# The arrays are mutable, so hold a snapshot rather than references.
	if previous==current: return
	previous=current.duplicate(true)
	for i in 3:
		var state=status(s,i)
		var unit=i if state==INBOUND else i+3
		var caption=["READY","RECEIVE","SEND","CLEAR"][state]
		if s.moving==unit and state in [INBOUND,OUTBOUND]: caption="ROLLING"
		elif not s.locks[unit] and ((state==INBOUND and s.places[i]=="store") or (state==OUTBOUND and s.places[unit]=="cart")): caption="SECURE"
		var title="0%d   /   %s\n%s"%[i+1,caption,s.IDS[unit]]
		if last[i]==state and labels[i].text==title: continue
		last[i]=state
		labels[i].text=title
		labels[i].modulate=Color(COLORS[state].left(6)) if state!=STANDBY else Color("c7dae3")
		for lamp in lamps[i]: lamp.material_override=world.paint(COLORS[state])
