extends RefCounted
# An inspection pauses the shift. Only the observer moves, so crossing
# the apron cannot change a load, equipment pose or mission result.
const NAMES=["Cargo door","Turbofan","Tug","Freight shed","Nose gear","Loader","Freight ticket"]
const RADIUS=Vector2(.29,.29)
var active=false
var station=0
var unit=-1
var position=Vector2.ZERO
var yaw=0.
var pitch=0.
var distance=0.
var stride=0.
var velocity=Vector2.ZERO
var wait_controls=false
var wait_action=false
var moved=false
var saved_clean=false

func clear(s,p):
	if s.blocked(p,RADIUS): return false
	if Rect2(-8.65,2.7,2.85,.82).has_point(p): return false
	if Rect2(-24.99,8.8,1.18,1.1).has_point(p): return false
	if Rect2(-3.45,4.,1.3,5.8).has_point(p): return false
	if Rect2(-36.,9.5,12.,5.).has_point(p) and s.busy=="rollers" and s.job==3: return false
	var forward=Vector2.from_angle(s.heading)
	var box=Rect2(p-RADIUS,2.*RADIUS)
	if s.overlaps(s.tug,forward,s.TUG_SIZE,box): return false
	for i in 4:
		var angle=Vector2.from_angle(s.angles[i])
		if s.overlaps(s.carts[i]+angle*.36,angle,s.DOLLY_SIZE+Vector2(.36,0),box): return false
	return true

func place(s,index):
	var aim=Vector3(0.,4.72,3.)
	var focus_unit=-1
	var origin=Vector2(-6.5,9.8)
	match index:
		1:
			origin=Vector2(3.08,8.5)
			aim=Vector3(7.,4.65 if s.atlas else 2.32,7.92)
		2:
			var dir=Vector2.from_angle(s.heading)
			origin=s.tug+dir*3.2+Vector2(-dir.y,dir.x)*3.65
			aim=s.xyz(s.tug,1.16)
		3:
			origin=Vector2(-18.3,11.)
			aim=Vector3(-29.,1.25,12.)
		4:
			origin=Vector2(-11.8,5.25)
			aim=Vector3(-7.25,1.07,0.)
		5:
			origin=Vector2(4.7,9.99)
			aim=Vector3(0.,1.64,6.2+s.loader.y)
		6:
			for place in ["rack","cart","store"]:
				for i in 6:
					if s.places[i]==place and s.moving!=i:
						focus_unit=i
						break
				if focus_unit>=0: break
			if focus_unit<0: return false
			var pose=s.pose(focus_unit)
			var dir=Vector2.from_angle(pose.w)
			var side=Vector2(-dir.y,dir.x)*(-1 if s.places[focus_unit]=="store" else 1)
			var mark=Vector2(pose.x,pose.z)+dir*.735+side*1.175
			origin=mark+side*1.03
			if not clear(s,origin): origin=mark+side*.85
			aim=s.xyz(mark,pose.y+.433)
	# Search around the selected point if the player parked there.
	for ring in 14:
		for j in (1 if ring==0 else 16):
			var p=origin+Vector2.from_angle(j*TAU/16)*ring*.53
			if not clear(s,p): continue
			var d=aim-s.xyz(p,1.67)
			if Vector2(d.x,d.z).length()<.72: continue
			position=p
			yaw=atan2(d.z,d.x)
			pitch=asin(d.normalized().y)
			unit=focus_unit
			station=index
			distance=0.
			stride=0.
			velocity=Vector2.ZERO
			moved=false
			return true
	return false

func toggle(game):
	var hud=game.hud
	if active:
		active=false
		wait_controls=true
		wait_action=true
		hud.clean=saved_clean
		game.update_camera(0.)
	else:
		if not place(game.s,0): return
		saved_clean=hud.clean
		hud.clean=false
		active=true
		wait_controls=true
		game.sound.update(game.s,true)
		show(game,0.)
	hud.menu=false
	hud.holds.clear()
	hud.drag.clear()

func command(game,key):
	match key:
		"walk","cancel","action","menu": toggle(game)
		"clean": game.hud.clean=not game.hud.clean
		"camera","next","previous":
			var direction=-1 if key=="previous" else 1
			for step in range(1,NAMES.size()+1):
				if place(game.s,posmod(station+step*direction,NAMES.size())): break
		"sun": game.world.set_day(not game.world.day)
		"graphics": game.graphics(not game.economy)

func look(delta):
	yaw=wrapf(yaw+delta.x,-PI,PI)
	pitch=clampf(pitch-delta.y,-1.32,1.32)

func move(s,dt,axis,fast):
	var front=Vector2.from_angle(yaw)
	var desired=front*axis.y+Vector2(-front.y,front.x)*axis.x
	velocity=velocity.move_toward(desired.limit_length()*(3.25 if fast else 1.65),dt*9.)
	var start=position
	var delta=velocity*dt
	var count=maxi(1,ceili(delta.length()/.09))
	for i in count:
		var x=position+Vector2(delta.x/count,0)
		if clear(s,x): position=x
		var z=position+Vector2(0,delta.y/count)
		if clear(s,z): position=z
	var travel=start.distance_to(position)
	distance+=travel
	stride=lerpf(stride,minf(1.,travel/maxf(.0001,dt)),1.-exp(-dt*12.))
	moved=moved or distance>.35

func show(game,dt):
	var pos=game.s.xyz(position,1.67+.022*stride*sin(distance*8.5))
	var forward=Vector3(cos(yaw)*cos(pitch),sin(pitch),sin(yaw)*cos(pitch))
	game.camera.fov=lerpf(44.,70.,smoothstep(.08,1.3,distance)) if unit>=0 else 70.
	game.camera.cull_mask=15 | (1<<6)
	game.camera.look_at_from_position(pos,pos+forward)
	game.world.update_detail(pos)
	if game.reflection:
		game.mirrors.sync(false,game.world,game.s,dt)
		if not game.economy: game.reflection.sync(game.camera,game.world,game.s,dt)

func draw(h):
	if h.clean: return
	var w=h.size.x
	var bottom=h.size.y
	h.box(Rect2(22,20,320,84),h.NAVY)
	h.words(Vector2(41,51),"WALKAROUND    /    PAUSED",16,h.MINT,true)
	h.words(Vector2(41,86),"Stand 07" if moved else NAMES[station],24,h.WHITE,true)
	if unit>=0 and not moved:
		var s=h.root.s
		var status="SECURED" if s.locks[unit] else "RELEASED"
		h.box(Rect2(22,112,320,84),h.NAVY)
		h.words(Vector2(41,144),"%s    /    %d kg"%[s.IDS[unit],s.KG[unit]],21,h.WHITE,true)
		h.words(Vector2(41,178),"BAY %s    /    %s"%[s.SLOTS[s.BAYS[unit]-1],status],17,h.MINT if s.locks[unit] else h.AMBER,true)
	h.button("action",Rect2(w-244,20,222,77),"E    Back to shift",h.MINT,h.NAVY)
	h.button("next",Rect2(w-244,bottom-105,222,80),("Next view" if h.touch_ui() else "C    Next view"),h.NAVY,h.WHITE)
	h.button("clean",Rect2(w-244,bottom-196,222,78),"H    Hide HUD")
	h.arrows()
	var tip="Drag to look   /   Arrows to walk" if h.touch_ui() else "WASD   Walk     /     Drag to look     /     Shift   Jog"
	var y=bottom-300 if h.tall else bottom-72
	h.box(Rect2(w/2-220,y,440,51),h.NAVY)
	h.words(Vector2(w/2-199,y+32),tip,17,h.FAINT,true)
