extends Node3D
const Shift=preload("res://shift.gd")
const Career=preload("res://career.gd")
@export var quick_play=false
var freight=preload("res://freight_run.gd").new()
var rush=preload("res://rush.gd").new()
var career=Career.new()
var checkpoint=preload("res://checkpoint.gd").new()
var milestone=0
const Crew=preload("res://crew.gd")
var crew=Crew.new()
var dispatch=preload("res://dispatch.gd").new()
var active_job
var recorded=false
var results_delay=0.
var s=Shift.new()
var world=preload("res://equipment.gd").new()
var hud=preload("res://hud.gd").new()
var reflection=preload("res://reflection.gd").new()
var mirrors
var watch=preload("res://follow.gd").new()
var previous_view=-1
var glance=0.
var camera=Camera3D.new()
var views=["Auto","Driver","Loader","Deck","Chase","Stand","Apron"]
var view=0
var orbit=0.0
var pitch=0.0
var zoom=1.0
var muted=false
var economy=false
var road=preload("res://road.gd").new()
var sound=preload("res://sound.gd").new()
var last_focus=Vector3.ZERO
var last_eye=Vector3.ZERO

var replay=preload("res://replay.gd").new()
var previous_record=[]
var school=preload("res://training.gd").new()
var walk=preload("res://walk.gd").new()
var aim=preload("res://aim.gd").new()

func _ready():
	# An external SceneTree script owns input and time during replay tests.
	hud.pause_on_focus_loss=get_tree().get_script()==null
	if get_tree().get_script()==null:
		career.open("user://roster-v1.json")
		checkpoint.open("user://pallet-v1.json",career.unlocked())
		if not career.records.is_empty() or not checkpoint.data.is_empty():
			hud.board=true
			hud.selected=career.unlocked() if checkpoint.data.is_empty() else checkpoint.data[0]
			s=Shift.new(hud.selected)
	milestone=s.job+s.collected
	add_child(world)
	world.build(s)
	world.set_flight(s)
	add_child(camera)
	if DisplayServer.get_name()!="headless":
		add_child(reflection)
		reflection.setup(world)
		mirrors=preload("res://mirrors.gd").new()
		add_child(mirrors)
		mirrors.setup(world)
	else:
		reflection.free()
		reflection=null
	add_child(sound)
	var canvas=CanvasLayer.new()
	add_child(canvas)
	hud.root=self
	canvas.add_child(hud)
	world.sync(s,0)
	update_camera(0)
	Engine.max_fps=60
	if quick_play:
		s.toggle_operator()
		rush.open(self)

func graphics(value):
	economy=value
	Engine.max_fps=30 if economy else 60
	world.economy=economy
	world.set_day(world.day)
	world.update_rain_density()
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if economy else Viewport.MSAA_2X
	if reflection:
		world.ground.set_shader_parameter("mirror_strength",0. if economy else 1.)
		reflection.last_state=[]
		reflection.elapsed=1.
		mirrors.interval=.095 if economy else mirrors.full_interval
		if economy: reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED
	hud.menu=false

func start_flight(index):
	var precise=s.precision
	var retain=s.operator
	if index==-1:
		if dispatch.problem()!="": return
		active_job=dispatch
		s=active_job.create_shift()
	elif index==-2:
		s=active_job.create_shift()
	else: s=Shift.new(index)
	if retain: s.toggle_operator()
	crew.choose(crew.mode,s)
	if precise and retain: s.set_precision(true)
	enter_stand()

func enter_stand():
	if not school.active: replay.reset()
	road.update(s,0.)
	milestone=s.job+s.collected
	recorded=false
	previous_record=[]
	results_delay=0.
	world.last_loader_z=s.loader.y
	world.last_loader_distance=s.loader_distance
	world.set_flight(s)
	if s.incoming: school.approach.show(world)
	elif not school.approach.active: school.approach.hide()
	hud.confirm=false
	hud.manifest=false
	hud.clean=false
	hud.menu=false
	hud.board=false
	hud.planner=false
	hud.holds.clear()
	hud.drag.clear()
	view=0
	orbit=0
	pitch=0
	zoom=1
	world.sync(s,0.)
	update_camera(0.)

func can_resume():
	return not checkpoint.data.is_empty() and (not s.started or s.finished)

func resume_selected():
	return can_resume() and checkpoint.data[0]==hud.selected

func resume_flight():
	s=checkpoint.restore(crew)
	enter_stand()
	s.warn("Resumed at the last secured pallet")

func command(k):
	if k=="rear": return # Held and sampled by the Driver camera.
	if k=="camera" and view==1:
		for id in hud.holds.keys():
			if hud.holds[id]=="rear": hud.holds.erase(id)
	if replay.active:
		replay.handle(self,k)
		return
	if k=="replay" and s.finished and not (hud.manifest or hud.board or hud.planner or hud.confirm):
		replay.open(self)
		return
	# A menu or transfer must not inherit a deflected stick.
	if k not in ["stick","brake","creep","w","a","s","d","camera","sun","graphics","audio"]:
		for id in hud.holds.keys():
			if hud.holds[id]=="stick": hud.holds.erase(id)
	if hud.interrupted:
		if k in ["continue_shift","action","cancel"]:
			hud.interrupted=false
			hud.holds.clear()
			hud.drag.clear()
			walk.wait_controls=true
			walk.wait_action=true
			hud.queue_redraw()
		return
	if freight.active:
		freight.command(self,k)
		return
	if rush.active and (k=="freight" or (k in ["bridge","lift","crew"] and (not s.started or rush.done()))):
		rush.command(self,"board")
		freight.open(self,k=="bridge")
		if k=="lift": freight.practice_bend(self)
		if k=="crew": freight.relay.chain.open(self,freight)
		return
	if rush.active:
		rush.command(self,k)
		return
	if k in ["rush","freight"] and not (s.started or s.finished or s.incoming or school.active or walk.active or hud.guide or hud.manifest or hud.confirm or hud.planner):
		if k=="freight": freight.open(self)
		else: rush.open(self)
		return
	if walk.active:
		walk.command(self,k)
		return
	if hud.manifest and hud.sheet.choose(k): return
	if k=="list" and not hud.manifest: hud.sheet.selected=hud.sheet.focus(s)
	if school.handle(self,k): return
	if not s.incoming and k=="training" and not (hud.confirm or hud.manifest or hud.board or hud.planner or s.finished):
		school.open(self)
		return
	if not s.incoming and k=="walk" and not (hud.guide or hud.confirm or hud.manifest or hud.board or hud.planner or s.finished):
		walk.toggle(self)
		return
	if hud.guide or (k=="guide" and not (hud.planner or hud.board or hud.confirm or hud.manifest or s.finished)):
		if k in ["guide","cancel"]:
			hud.guide=not hud.guide
			hud.menu=false
			hud.holds.clear()
			hud.drag.clear()
		return
	if hud.planner:
		if k in ["cancel","board","custom"]:
			hud.planner=false
			hud.board=true
		elif k=="previous": dispatch.selected=posmod(dispatch.selected-1,7)
		elif k=="next": dispatch.selected=posmod(dispatch.selected+1,7)
		elif k in ["left","right"]: dispatch.change(dispatch.selected,-1 if k=="left" else 1)
		elif k.begins_with("option"):
			dispatch.selected=int(k.right(1))
			dispatch.change(dispatch.selected)
		elif k=="action" and dispatch.problem()=="":
			if s.started and not s.finished:
				hud.selected=-1
				hud.planner=false
				hud.confirm=true
				hud.switching=true
			else: start_flight(-1)
		return
	if k=="custom" and not hud.confirm and not hud.manifest:
		if active_job==dispatch: dispatch=active_job.draft()
		hud.board=false
		hud.planner=true
		hud.clean=false
		hud.menu=false
		hud.holds.clear()
		hud.drag.clear()
		return
	if hud.board and can_resume():
		if k=="resume" or (k=="action" and resume_selected()) or (k in ["cancel","board"] and not s.started and not s.custom and s.flight==checkpoint.data[0]):
			resume_flight()
			return
	if k=="cancel":
		var back_to_slot=hud.confirm and hud.switching and can_resume()
		hud.clean=false
		hud.menu=false
		hud.confirm=false
		hud.manifest=false
		hud.board=back_to_slot
		if back_to_slot: hud.selected=checkpoint.data[0]
		return
	if k=="board" and not hud.confirm and not hud.manifest:
		hud.board=not hud.board
		hud.selected=checkpoint.data[0] if can_resume() else (career.unlocked() if s.finished or not s.started else s.flight)
		hud.clean=false
		hud.holds.clear()
		hud.drag.clear()
		hud.menu=false
		return
	if hud.board:
		if k.begins_with("flight"):
			hud.selected=int(k.right(1))
		elif k=="previous": hud.selected=posmod(hud.selected-1,Career.FLIGHTS.size())
		elif k=="next": hud.selected=posmod(hud.selected+1,Career.FLIGHTS.size())
		elif k=="action" and hud.selected<=career.unlocked():
			if (s.started and not s.finished) or can_resume():
				hud.board=false
				hud.confirm=true
				hud.switching=true
			else: start_flight(hud.selected)
		return
	if k=="yes" and hud.confirm:
		start_flight(hud.selected if hud.switching else (-2 if s.custom else s.flight))
		return
	if s.finished and (k=="list" or hud.manifest):
		if k in ["action","list","yes"]: hud.manifest=not hud.manifest
		return
	if s.finished and k in ["action","yes"]:
		if results_delay>0: return
		if s.custom: start_flight(-2)
		else: start_flight(mini(s.flight+1,career.unlocked()) if s.flight+1<Career.FLIGHTS.size() else s.flight)
		return
	if hud.confirm or s.finished: return
	if s.incoming:
		if k=="recover" or (k=="action" and s.incoming.failed!=""):
			hud.holds.clear()
			hud.drag.clear()
			walk.wait_controls=true
		match k:
			"precision":
				if s.incoming.settling>0.: return
				var assist=s.assisted
				crew.choose(Crew.SOLO,s)
				if not s.operator: s.toggle_operator()
				s.set_precision(not s.precision)
				s.assisted=assist
				s.jogging=absf(s.incoming.speed)>.02
				s.notice=0.
			"action": s.action()
			"recover": s.incoming.reset_line(s)
			"camera":
				view=2 if view==0 else 0
				orbit=0.
				pitch=0.
				zoom=1.
			"sun": world.set_day(not world.day)
			"graphics": graphics(not economy)
			"audio": muted=not muted
			"reset":
				hud.switching=false
				hud.confirm=true
			"clean": hud.clean=not hud.clean
		return
	if k=="crew" and not hud.manifest:
		s.set_precision(false)
		crew.choose((crew.mode+1)%Crew.MODES.size(),s)
		hud.menu=false
		s.warn(Crew.MODES[crew.mode]+"    /    G to switch crew")
		return
	if k=="list":
		hud.manifest=not hud.manifest
		return
	if hud.manifest: return
	if crew.mode==Crew.DRIVER and k in ["action","bridge","lift","bay1","bay2","bay3"]: return
	if crew.mode==Crew.LOADER and crew.driving(s) and k in ["action","bridge","lift"]: return
	if crew.mode==Crew.PAIR and k=="action" and crew.driving(s) and not crew.signed_off:
		crew.handoff(s)
		return
	match k:
		"bay1","bay2","bay3":
			if s.confirm_bay(int(k.right(1))) and not muted: sound.channels.click.play()
		"precision":
			crew.choose(Crew.SOLO,s)
			if not s.operator: s.toggle_operator()
			s.set_precision(not s.precision)
			hud.menu=false
			s.warn("Manual dock   /   A D align, W S travel" if s.precision else "Dock assist enabled")
		"operator":
			s.set_precision(false)
			crew.choose(Crew.SOLO,s)
			s.toggle_operator()
			hud.menu=false
		"pad_mode":
			if hud.menu:
				hud.holds.clear()
				hud.thumb.enabled=not hud.thumb.enabled
		"menu": hud.menu=not hud.menu
		"clean":
			hud.clean=not hud.clean
			hud.menu=false
		"reset":
			hud.switching=false
			hud.confirm=true
		"action":
			if not muted and s.busy=="": sound.channels.click.play()
			s.action()
		"camera":
			view=(view+1)%views.size()
			orbit=0
			pitch=0
			zoom=1
		"lift": s.axis("lift",s.LOW if s.lift==s.HIGH else s.HIGH)
		"bridge": s.axis("bridge",3.55 if s.bridge==s.HIGH else s.HIGH)
		"sun": world.set_day(not world.day)
		"recover": s.recover()
		"audio": muted=not muted
		"graphics": graphics(not economy)

func update_camera(dt,subject=null):
	if subject==null: subject=s
	var focus=Vector3(0,3.31,5.5)
	var offset=Vector3(-12.4,4.7,15.6)
	var step=subject.plan()
	var depot=subject.job==3 and subject.tug.x<-17 and absf(subject.tug.y-subject.LANE)<2.0 and subject.tug.x>-26
	var follow=(subject.assisted or not subject.parked() or step[1]=="drive") and not depot
	var first=false
	var direction=Vector3(cos(subject.heading),0,sin(subject.heading))
	if view!=1 or previous_view!=1: glance=0.
	var driver=world.tug.position+Vector3.UP*1.68+direction*.28
	var eye=Vector3.ZERO
	# Hide only the body containing the first-person camera. Hands and
	# controls keep their world poses. Layer 5 is the apron reflection.
	camera.cull_mask=3 | (1<<6) | (0 if view==1 else 4) | (0 if view==2 else 8)
	camera.fov=55
	if view==0 and freight.active:
		if freight.relay.on:
			var portrait=get_viewport().size.x<get_viewport().size.y
			if freight.relay.leg==freight.relay.TRUCK:
				focus=world.tug.position+Vector3(2.8,.8,0.)
				var lift=smoothstep(23.,31.,subject.tug.x)
				if portrait:
					focus.z=lerpf(focus.z,freight.relay.path(subject.tug.x+4.8),.65)
				var chase=Vector3(-9.5,2.8,-1.45) if portrait else Vector3(-7.9,2.8,3.65)
				if portrait and freight.relay.chain.diversion.route:
					# Peek around the pallet while staying under the wing.
					chase=Vector3(-7.4,2.8,3.55)
				# Bring the load above the controls as the train enters the dock.
				var arrival=smoothstep(28.,35.,subject.tug.x)
				focus.x-=5.6*arrival
				focus.z=lerpf(focus.z,19.,arrival*.6)
				offset=chase.lerp(Vector3(-11.,12.,-2.) if portrait else Vector3(-9.,10.,-4.),lift)
				camera.fov=88 if portrait else 72
			else:
				focus=Vector3(32.,1.42,20.)
				offset=Vector3(-6.4,4.8,-3.1)
				if portrait and freight.relay.chain.bonus.active:
					focus.z=20.35
					offset*=1.24
		elif freight.phase==freight.SPOT:
			focus=Vector3(0,1.5,8.45)
			offset=Vector3(-10.,7.9,6.2)
		else:
			focus=Vector3(0,subject.lift+.68,clampf(subject.pose(0).z,6.6,10.6))
			offset=Vector3(-7.8,4.25,3.2)
	elif view==0 and subject.loader_driving:
		focus=world.base.to_global(Vector3(0,1.2,5.4))
		offset=Vector3(1.,10.,10.5).rotated(Vector3.UP,subject.loader_yaw)
		camera.fov=65
	elif view==0 and school.course.on:
		# Drop to just above the cab before the leading edge. Keep the
		# low angle until the following camera has cleared the trailing edge.
		var low=smoothstep(-1.,9.,subject.tug.x)*(1.-smoothstep(28.,38.,subject.tug.x))
		focus=world.tug.position+Vector3(2.1+1.7*low,.65*low,0.)
		var high=Vector3(-12.,13.5,0.)
		if get_viewport().size.x<get_viewport().size.y: high*=1.34
		offset=high.lerp(Vector3(-6.8,2.95,0.),low)
		camera.fov=67+7*low
	elif view==0:
		if subject.arrival and (subject.door<1. or subject.busy=="door") and not follow:
			var phase=subject.busy if subject.busy!="" else step[1]
			if phase=="chocks":
				focus=Vector3(-7.25,.69,1.)
				offset=Vector3(-3.6,1.5,4.5)
			elif phase=="cones":
				focus=Vector3(-3.4,.71,5.4)
				offset=Vector3(-5.3,4.2,4.8)
			else:
				focus=Vector3(0,5.4,2.4)
				offset=Vector3(-8.6,2.8,7.4)
		elif subject.manual_dock():
			focus=Vector3(0,3.86,3.16)
			offset=Vector3(-3.2,4.3,6.4)
		elif depot:
			focus=Vector3(-29,1.3,12)
			offset=Vector3(6,10,-10)
		elif follow:
			focus=world.tug.position-direction*5+Vector3.UP
			# Keep the sightline on the apron side of the freight shed.
			var turn_in=1.0-smoothstep(-16.0,-6.0,subject.tug.x)
			offset=Vector3(-3,9,14).lerp(Vector3(5.7,13,-5.9),turn_in)
		elif subject.started and subject.job<6:
			var i=subject.job
			var pos=world.units[i].position
			focus=Vector3(clampf(pos.x,-1,1),clampf(pos.y+.32,1.6,4.65),clampf(pos.z,3.1,10.3))
			offset=Vector3(-7.4,4.9,6.2)
	elif view==1:
		first=true
		# Look past the left seat edge. Keep the head inside the cab
		# and restore the player's own forward sight line on release.
		var pad=active_pad()
		var stick=pad>=0 and Input.get_joy_axis(pad,JOY_AXIS_RIGHT_Y)>.63
		var rear=held("rear",KEY_Q)>0 or stick
		glance=move_toward(glance,1. if rear else 0.,dt*3.5)
		var amount=smoothstep(0.,1.,glance)
		var left_side=Vector3.UP.cross(direction)
		eye=driver+Vector3.UP*road.bump+(left_side*.464-direction*.14+Vector3.UP*.064)*amount
		focus=eye+direction.rotated(Vector3.UP,2.91*amount)-Vector3.UP*(.14+road.pitch+.021*amount)
		camera.fov=78+6*amount
	elif view==2 and freight.active:
		# Stand at the rear rail so the work light and the staged load
		# do not obscure the receiving rollers. Follow the final handoff.
		first=true
		eye=world.stages[0].global_position+Vector3(2.08,1.72,1.62)
		var toward_dolly=smoothstep(subject.DECK.y,subject.LANE,subject.pose(0).z)
		focus=subject.point(0,"lift").lerp(subject.point(0,"cart"),toward_dolly)+Vector3(0,.53,.18)
		camera.fov=79
	elif view==2:
		first=true
		eye=world.stages[0].global_position+Vector3(2.17,1.68,.285)
		var gaze=watch.look(subject,dt if previous_view==2 else 0.)
		if subject.loader_driving:
			eye=world.stages[0].to_global(Vector3(2.17,1.68,.285))
			gaze=Vector3(-.22,-.48,-1.).normalized().rotated(Vector3.UP,subject.loader_yaw)
		# Lean past the rear corner post when monitoring the lowered deck.
		var lean=Vector3.ZERO if subject.loader_driving else Vector3(.292,.041,.396)*smoothstep(.06,.63,gaze.z)
		eye+=lean
		focus=eye+gaze
		camera.fov=79
	elif view==3:
		first=true
		eye=Vector3(-3.4,6.11,-.8)
		focus=Vector3(0,5.57,.63)
		camera.fov=82
	elif view==4:
		focus=world.tug.position+Vector3.UP
		offset=-direction*6+Vector3.UP*3+direction.cross(Vector3.UP)*3
	elif view==6:
		focus=Vector3(2,3,3)
		offset=Vector3(-11,-1.25,22)
	else:
		focus=Vector3(5,3,3)
		offset=Vector3(-27,13,35)
	if first:
		var dir=(focus-eye).rotated(Vector3.UP,orbit)
		focus=eye+dir.rotated(dir.normalized().cross(Vector3.UP).normalized(),-pitch)
	else:
		offset=offset.rotated(offset.normalized().cross(Vector3.UP).normalized(),pitch).rotated(Vector3.UP,orbit)
		eye=focus+offset*(maxf(.9,zoom) if view==0 and school.course.on else zoom)
		eye.y=maxf(.46,eye.y)
		if view==0 and school.course.on:
			# Orbit and scroll zoom can lift the camera above the wing.
			# Keep the entire viewing segment low until both ends are clear.
			var near_edge=smoothstep(-2.,10.,maxf(eye.x,focus.x))
			var far_edge=1.-smoothstep(23.,35.,minf(eye.x,focus.x))
			eye.y=lerpf(eye.y,minf(eye.y,3.6),near_edge*far_edge)
	if freight.relay.on and freight.relay.leg==freight.relay.TRUCK and view==0:
		eye.y=minf(eye.y,3.6+14.*smoothstep(23.,31.,subject.tug.x))
	elif not first and not (view==0 and school.course.on) and get_viewport().size.x<get_viewport().size.y:
		eye=focus+(eye-focus)*(2.12 if freight.active and freight.phase==freight.SPOT else 1.48)
	var blend=1.0 if first or dt==0 or view!=0 else 1-exp(-dt*4)
	last_eye=last_eye.lerp(eye,blend)
	last_focus=last_focus.lerp(focus,blend)
	camera.look_at_from_position(last_eye,last_focus)
	if view==1: camera.rotate_object_local(Vector3.BACK,road.roll)
	previous_view=view
	world.update_detail(last_eye)
	if reflection!=null:
		if not economy: reflection.sync(camera,world,subject,dt)
		mirrors.sync(view==1 and glance<.45,world,subject,dt)

func stick_down(pad):
	return Input.is_joy_button_pressed(pad,JOY_BUTTON_LEFT_STICK)

func active_pad():
	var pads=Input.get_connected_joypads()
	return pads[0] if not pads.is_empty() else -1

func held(key,code):
	return float(Input.is_physical_key_pressed(code) or hud.holds.values().has(key))

func _process(dt):
	if replay.active:
		replay.update(self,dt)
		return
	if hud.interrupted: return
	if rush.active and rush.done():
		sound.update(s,true)
		hud.queue_redraw()
		return
	if school.active and (school.choosing or school.passed):
		school.delay=maxf(0.,school.delay-dt)
		sound.update(s,true)
		hud.queue_redraw()
		return
	if not hud.guide and not hud.manifest and not hud.confirm and not hud.board and not hud.planner:
		var gas=held("w",KEY_W)-held("s",KEY_S)
		var turn=held("a",KEY_A)-held("d",KEY_D)
		var thumb=hud.thumb.axes(hud)
		if not walk.active and not s.manual_dock():
			if gas==0: gas=-thumb.y
			if turn==0: turn=-thumb.x
		var brake=held("brake",KEY_SPACE)>0
		var pad=active_pad()
		if pad>=0:
			var throttle=Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)-Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT)
			var axis=Input.get_joy_axis(pad,JOY_AXIS_LEFT_X)
			if absf(throttle)>.09 and gas==0: gas=throttle
			if absf(axis)>.13 and turn==0: turn=-signf(axis)*(absf(axis)-.13)/.87
			brake=brake or Input.is_joy_button_pressed(pad,JOY_BUTTON_B)
		var shift_down=held("creep",KEY_SHIFT)>0 or (pad>=0 and stick_down(pad))
		if shift_down and not rush.active and not freight.relay.on: gas*=.15
		dt=minf(dt,.18)
		if walk.wait_controls:
			if gas==0 and turn==0: walk.wait_controls=false
			gas=0.
			turn=0.
		if freight.active:
			freight.update(self,dt,gas,-turn*(.22 if shift_down and not freight.relay.on else 1.),brake,shift_down)
			return
		if walk.active:
			var axis=Vector2(held("d",KEY_D)-held("a",KEY_A),held("w",KEY_W)-held("s",KEY_S))
			if pad>=0:
				var left=Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),-Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y))
				var right=Vector2(Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X),Input.get_joy_axis(pad,JOY_AXIS_RIGHT_Y))
				if left.length()>.15: axis=left
				if right.length()>.15: walk.look(right*dt*2.2)
			walk.move(s,dt,Vector2.ZERO if walk.wait_controls else axis,held("creep",KEY_SHIFT)>0)
			walk.show(self,dt)
			hud.queue_redraw()
			return
		var engaged=Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_ENTER) or hud.holds.values().has("action")
		if s.busy in ["bridge","lift"]:
			engaged=engaged or held(s.busy,KEY_B if s.busy=="bridge" else KEY_L)>0
		if pad>=0:
			engaged=engaged or Input.is_joy_button_pressed(pad,JOY_BUTTON_A)
			if s.busy in ["bridge","lift"]:
				engaged=engaged or Input.is_joy_button_pressed(pad,JOY_BUTTON_LEFT_SHOULDER if s.busy=="bridge" else JOY_BUTTON_RIGHT_SHOULDER)
		if walk.wait_action:
			if not engaged: walk.wait_action=false
			engaged=false
		if school.active and school.selected in [1,3]:
			gas=0.
			turn=0.
		if not school.active and replay.stand!=s: replay.capture(s)
		var count=maxi(1,ceili(dt*60))
		for j in count:
			if rush.active:
				rush.advance(self,dt/count,gas,turn,brake,shift_down)
				continue
			if school.course.on and school.course.reason!="": break
			if school.approach.active:
				school.approach.tick(s,dt/count,gas,turn,brake)
				continue
			if s.incoming:
				s.update(dt/count,gas,turn,brake)
				if not s.incoming:
					school.approach.hide()
					hud.holds.clear()
					walk.wait_controls=true
					walk.wait_action=true
					break
				continue
			var values=crew.controls(s,dt/count,gas,turn,brake,engaged)
			s.update(dt/count,values[0],values[1],values[2],values[3])
			if school.course.on: school.course.check_train(s)
		if not s.incoming and crew.mode!=Crew.LOADER and not school.course.on and not school.approach.active: aim.update(s,s.plan(true),dt)
		else: aim.visible=false
		if not school.active and s.started and not recorded: replay.capture(s)
		if rush.active: rush.show(world)
		else: school.update(self,dt)
		var waiting=crew.mode==Crew.PAIR and crew.driving(s) and not crew.signed_off
		if not s.incoming and not school.course.on and not school.approach.active:
			for guide in world.marshallers: guide.signal_train(s,dt,waiting)
		results_delay=maxf(0,results_delay-dt)
		if milestone!=s.job+s.collected:
			milestone=s.job+s.collected
			checkpoint.capture(s,crew.mode)
		if s.finished and not recorded:
			checkpoint.clear_flight(s)
			if not s.custom: previous_record=career.records.get(Career.FLIGHTS[s.flight].id,[])
			career.complete(s)
			recorded=true
			results_delay=.55
		var strikes=road.update(s,dt)
		if not muted and not strikes.is_empty(): sound.road_noise(strikes)
		world.sync(s,dt,turn,brake or s.auto_brake,aim)
		update_camera(dt)
	sound.update(s,muted or hud.guide or hud.manifest or hud.confirm or hud.board or hud.planner,view==1,-world.wiper.rotation.x,world.departure)
	hud.queue_redraw()
