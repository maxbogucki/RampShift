extends "res://course.gd"

# Extra clearance line before the usual relay gate. Track every trailer
# separately so reversing across either line revokes that crossing.
const CART=Rect2(4.6,14.52,2.8,1.46)
const BONUS=[0,150,300]
const LIMIT=[10,17,14]
const NAMES=["Dock","Wide","Shortcut"]
var route=0
var lamps_a=[]

func configure(w,parent,choice):
	route=choice
	if scene:
		scene.free()
		scene=null
	lamps_a.clear()
	cleared.fill(0)
	reason=""
	if route==0: return
	gates=[Vector2(6.,11.80 if route==1 else 18.5)]
	width=2.50 if route==1 else 2.18
	scene=w.group(parent)
	var cart=w.group(scene,Vector3(6.,0.,15.25))
	w.shape(cart,Vector3(0,.85,0),Vector3(2.78,1.04,1.26),w.ORANGE)
	w.shape(cart,Vector3(0,1.39,0),Vector3(2.8,.09,1.3),w.WHITE)
	w.shape(cart,Vector3(0,1.55,0),Vector3(.18,.24,.18),w.AMBER+"+","round")
	w.shape(cart,Vector3(-1.399,.94,0),Vector3(.02,.56,1.2),w.INK)
	w.label(cart,"GPU  04",Vector3(-1.416,.95,0),.22,w.WHITE,-PI/2)
	for side in [-1,1]:
		for axle in [-.89,.89]:
			w.shape(cart,Vector3(axle,.29,side*.63),Vector3(.58,.19,.58),w.BLACK,"round").rotation.x=PI/2
			w.shape(cart,Vector3(axle,.29,side*.73),Vector3(.27,.02,.27),w.STEEL,"round").rotation.x=PI/2
		for j in 9:
			w.shape(cart,Vector3(-1.17+j*.105,.97,side*.64),Vector3(.053,.52,.026),w.INK)
		w.shape(cart,Vector3(.54,.92,side*.64),Vector3(1.21,.36,.03),w.INK)
		w.label(cart,"400 Hz",Vector3(.54,.92,side*.67),.21,w.WHITE,0 if side>0 else PI)
		var z=gates[0].y+width*side
		w.shape(scene,Vector3(6,.73,z),Vector3(.21,1.46,.21),w.ORANGE)
		for y in [.3,.8,1.3]: w.shape(scene,Vector3(6,y,z),Vector3(.23,.18,.23),w.WHITE)
		lamps_a.append(w.shape(scene,Vector3(6,1.56,z),Vector3(.26,.19,.26),w.AMBER+"+"))
		w.shape(scene,Vector3(6,1.99,z),Vector3(.12,.59,.56),w.INK)
		w.label(scene,"1",Vector3(5.92,1.99,z),.37,w.WHITE,-PI/2)
		w.shape(scene,Vector3(17,2.44,16.8+side*3.64),Vector3(.12,.59,.56),w.INK)
		w.label(scene,"2",Vector3(16.92,2.44,16.8+side*3.64),.37,w.WHITE,-PI/2)
	for j in range(-16,36,2):
		var p=Vector3(j,.047,path(j))
		var v=Vector3(1,0,path(j+1)-p.z).normalized()
		for side in [-1,1]:
			w.bar(scene,p,p-v*.68+v.cross(Vector3.UP)*.37*side,.08,"29dbbf+")
	w.batch_rigid(cart,[])
	w.batch_rigid(scene,lamps_a)

func path(x):
	return 12.+6.5*(smoothstep(6.,24.,x) if route==1 else smoothstep(-12.,5.,x))

func check_train(s):
	for i in 5:
		var pos=s.tug if i==0 else s.carts[i-1]
		if absf(pos.x-6.)>4.: continue
		var yaw=s.heading if i==0 else s.angles[i-1]
		if s.overlaps(pos,Vector2.from_angle(yaw),s.TUG_SIZE if i==0 else s.DOLLY_SIZE,CART):
			hit_body=i
			hit_side=-1 if gates[0].y>CART.get_center().y else 1
			fail(s,"Power cart contact. Follow the mint arrows.")
			return
	super.check_train(s)

func selection(h):
	var left=h.size.x*.5-255
	var y=435 if h.tall else 191
	for j in 3:
		var chosen=j==route
		var caption=NAMES[j]+(" +%d"%BONUS[j] if j else "")
		if not h.touch_ui(): caption=str(j+1)+"  "+caption
		h.button("bay"+str(j+1),Rect2(left+172*j,y,166,60),caption,h.MINT if chosen else h.NAVY,h.NAVY if chosen else h.WHITE,16)
