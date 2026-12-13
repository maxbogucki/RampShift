extends RefCounted
# A loading-lane change, scored at each axle group's crossing. The physics
# tick never moves the train more than 7.5 cm between clearance checks.
var gates=[Vector2(-11,12),Vector2(7,18),Vector2(17,18)]
var finish=Vector2(36,18)
var width=3.55
const RADIUS=.24
var cleared=[0,0,0,0,0]
var reason=""
var scene
var markers=[]
var on=false
var last_gate=-1
var hit_body=-1
var hit_side=0

func start(s):
	on=true
	cleared.fill(0)
	last_gate=-1
	reason=""
	s.job=3
	s.places=["cart","cart","cart","rack","rack","rack"]
	s.lift=s.LOW
	s.straighten(-21.)
	s.weather="Day"

func fail(s,message):
	reason=message
	if not s.contact: s.collisions+=1
	s.contact=true
	s.speed=0.

func check_train(s):
	if reason!="": return
	if s.contact:
		fail(s,"Clearance stop")
		return
	for i in 5:
		var p=s.tug if i==0 else s.carts[i-1]
		var a=s.heading if i==0 else s.angles[i-1]
		var size=s.TUG_SIZE if i==0 else s.DOLLY_SIZE
		for gate in gates:
			if absf(p.x-gate.x)>2.5: continue
			for side in [-1,1]:
				var local=(gate+Vector2(0,side*width)-p).rotated(-a)
				if local.distance_squared_to(local.clamp(-size,size))<=RADIUS*RADIUS:
					hit_body=i
					hit_side=side
					fail(s,("Tug" if i==0 else "Dolly "+str(i))+" touched a cone")
					return
		var n=cleared[i]
		if n<gates.size() and p.x>=gates[n].x:
			if absf(p.y-gates[n].y)>width:
				hit_body=i
				hit_side=signf(p.y-gates[n].y)
				fail(s,"Missed gate "+str(n+1))
				return
			cleared[i]+=1
		elif n>0 and p.x<gates[n-1].x:
			cleared[i]-=1

func parked(s):
	return reason=="" and cleared.min()==3 and s.speed==0. and absf(s.heading)<.18 and absf(s.tug.x-finish.x)<1.25 and absf(s.tug.y-finish.y)<1.15

func path(x):
	return 12.+6.*smoothstep(-10.,9.,x)

func lookahead(s):
	return path(s.tug.x+3.5)-s.tug.y

func build(w):
	scene=w.group(w)
	for i in gates.size():
		var gate=gates[i]
		var lights=[]
		for side in [-1,1]:
			var p=Vector3(gate.x,0,gate.y+width*side)
			w.shape(scene,p+Vector3.UP*.032,Vector3(.47,.064,.47),w.BLACK)
			var mesh=CylinderMesh.new()
			mesh.height=.73
			mesh.top_radius=.057
			mesh.bottom_radius=.205
			mesh.radial_segments=12
			var cone=MeshInstance3D.new()
			cone.mesh=mesh
			cone.material_override=w.paint(w.ORANGE)
			cone.position=p+Vector3.UP*.425
			scene.add_child(cone)
			w.shape(scene,p+Vector3.UP*.47,Vector3(.26,.098,.26),w.WHITE,"round")
			lights.append(w.shape(scene,p+Vector3.UP*.831,Vector3(.14,.092,.14),w.AMBER+"+","round"))
		markers.append(lights)
		for j in range(-5,6):
			w.shape(scene,Vector3(gate.x,.017,gate.y+j*.6),Vector3(.19,.009,.32),w.WHITE)
	for j in range(-19,36,2):
		w.bar(scene,Vector3(j,.024,path(j)),Vector3(j+1.35,.024,path(j+1.35)),.058,w.TEAL)
	for k in [-1,1]:
		w.shape(scene,Vector3(finish.x,.017,finish.y+2.2*k),Vector3(5.6,.009,.145),w.TEAL)
		w.shape(scene,Vector3(finish.x+2.8*k,.017,finish.y),Vector3(.145,.009,4.4),w.TEAL)
	w.batch_rigid(scene,markers[0]+markers[1]+markers[2])

func show(w):
	if not scene: build(w)
	scene.visible=true
	var n=cleared.min()
	if last_gate==n: return
	last_gate=n
	for i in 3:
		for lamp in markers[i]:
			lamp.material_override=w.paint(w.TEAL+"+" if i<n else w.AMBER+"+")

func hide():
	on=false
	if scene: scene.visible=false

func draw(h,s):
	var w=h.size.x
	var y=h.size.y-(370 if h.tall else 144)
	var cx=w*.5
	var n=cleared.min()
	var done=cleared[0]
	var goal=gates[done] if done<3 else finish
	var dz=lookahead(s)
	var dx=goal.x-s.tug.x
	var txt="TUG TO GATE %d   /   %.1f m"%[done+1,dx] if done<3 else "PARK   /   %+.1f m"%dx
	var tip="Follow the mint line"
	if reason!="":
		txt=reason
		tip="Retry the course"
	elif done==3 and absf(dx)<1.25:
		tip="Straighten tug" if absf(s.heading)>=.18 else "Center tug" if absf(dz)>=1.15 else "Brake to park"
	elif dx<0: tip="Reverse to the box"
	elif done==3 and dx<4: tip="Creep to the box"
	elif absf(atan2(dz,3.5)-s.heading)>.09:
		tip="Ease right" if atan2(dz,3.5)>s.heading else "Ease left"
	elif absf(s.heading)>.085: tip="Hold this heading"
	h.box(Rect2(22,20,314,88),h.NAVY)
	h.words(Vector2(43,53),"RAMP SCHOOL    /    05",17,h.MINT,true)
	h.words(Vector2(43,89),"Loaded lane change",23,h.WHITE,true)
	h.box(Rect2(w-327,20,305,88),h.NAVY)
	h.words(Vector2(w-305,54),"GATES CLEARED    %d / 3"%n,19,h.MINT,true)
	h.words(Vector2(w-305,86),"4 dollies    /    3 loaded",18,h.WHITE)
	h.button("lessons",Rect2(22,121,188,64),"All drills")
	h.button("reset",Rect2(22,195,188,64),"Retry")
	h.button("camera",Rect2(w-210,121,188,64),"C    "+h.root.views[h.root.view])
	h.button("menu",Rect2(w-210,195,188,64),"Back to shift")
	h.box(Rect2(cx-232,y,464,121),h.NAVY)
	h.words(Vector2(cx-209,y+35),txt,21,h.WHITE,true)
	h.words(Vector2(cx+81,y+35),"%04.1f km/h"%(absf(s.speed)*3.6),18,h.AMBER,true)
	if reason!="":
		h.button("action",Rect2(cx-213,y+48,426,59),tip,h.AMBER,h.NAVY,22)
	else:
		h.draw_string(h.bold,Vector2(cx-210,y+88),tip,HORIZONTAL_ALIGNMENT_CENTER,420,23,h.MINT)
	h.arrows()
	var height=h.size.y
	h.button("brake",Rect2(w-270,height-133,242,108) if h.tall else Rect2(w-206,height-106,184,86),"Space   Brake")
	h.button("creep",Rect2(w-270,height-251,242,108) if h.tall else Rect2(w-206,height-199,184,86),"Shift   Creep")
	preload("res://bend.gd").draw(h,s)
