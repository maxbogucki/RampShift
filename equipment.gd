extends Node3D
const INK="14273b"
const DARK="202831"
const STEEL="657889"
const SILVER="aebdc4"
const WHITE="e8f0ed"
const ORANGE="ff6028"
const AMBER="ffb52b"
const TEAL="35e1bd"
const BLACK="101822"
var mats={}
var shapes={}
var instance_meshes={}
var tint_lookup={}
var day:=false
var warehouse=preload("res://warehouse.gd").new()
var tower=preload("res://tower.gd").new()
var scatter=preload("res://scatter.gd").new()
var sun:DirectionalLight3D
var env:Environment
var ground:ShaderMaterial
var tug:Node3D
var train:=[]
var units:=[]
var stages:=[]
var arms:=[]
var base:Node3D
var hatch:Node3D
var door_rig=preload("res://hatch.gd").new()
var operators=preload("res://operators.gd").new()
var stand_team=preload("res://stand.gd").new()
var cone_set=[]
var chock_set=[]
var signals=preload("res://signals.gd").new()
var lamps:=[]
var wheels:=[]
var roller_groups={}
var telescopes={}
var platform_stops={}
var raised_stops={}
var travel={}
var previous_z=0.0
var active_unit=-1
var tethers=[]
var pivots=[]
var links=[]
var cylinders=[]
var instruments=preload("res://instruments.gd").new()
var wiper
var windscreen=ShaderMaterial.new()
var rain_time=0.
var steer_wheel
var driver_wheels=[]
var running_gear=[[],[],[],[],[]]
var station=preload("res://deck_console.gd").new()
var uniform_builder=preload("res://uniform.gd").new()
var marshallers=[]

func group(parent,p:=Vector3.ZERO):
	var g=Node3D.new()
	parent.add_child(g)
	g.position=p
	return g

func paint(code:String):
	if not mats.has(code):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(code.substr(0,6))
		if code.ends_with("+"):
			m.emission_enabled=true
			m.emission=m.albedo_color
			m.emission_energy_multiplier=2.2
		if code in [STEEL,SILVER]:
			m.metallic=0.45
			m.roughness=0.32
		mats[code]=m
	return mats[code]

func shape(parent,p,d,color,kind="box"):
	var key=[color,kind]
	if not shapes.has(key):
		var mesh
		match kind:
			"box": mesh=BoxMesh.new()
			"round":
				mesh=CylinderMesh.new()
				mesh.height=1
				mesh.radial_segments=20
				mesh.rings=1
		mesh.material=paint(color)
		shapes[key]=mesh
		if not color.ends_with("+"):
			# Rigid parts using the same finish can share geometry. Keep
			# custom shaders, emissions and animated parts independent.
			var finish=[kind,mesh.material.metallic,mesh.material.roughness]
			if not instance_meshes.has(finish):
				var prototype=mesh.duplicate()
				var neutral=mesh.material.duplicate()
				neutral.albedo_color=Color.WHITE
				neutral.vertex_color_use_as_albedo=true
				neutral.vertex_color_is_srgb=true
				prototype.material=neutral
				instance_meshes[finish]=prototype
			tint_lookup[mesh]=instance_meshes[finish]
	var m=MeshInstance3D.new()
	m.mesh=shapes[key]
	parent.add_child(m)
	m.position=p
	m.scale=d
	if d.length()<0.7 or color.ends_with("+"): m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func label(parent,txt,p,size,color=WHITE,yaw=0.0):
	var l=Label3D.new()
	parent.add_child(l)
	l.position=p
	l.text=txt
	l.font_size=80
	l.pixel_size=size/80
	l.modulate=Color(color)
	l.outline_size=0
	l.rotation.y=yaw
	l.double_sided=false
	return l

func bar(parent,a,b,w,c):
	var m=shape(parent,(a+b)/2,Vector3(w,a.distance_to(b),w),c)
	m.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return m

var wheel_mesh
var distant_wheel
var all_wheels=[]
func update_detail(eye:Vector3):
	signals.aim(self,eye)
	for hub in all_wheels:
		var threshold=9.5 if hub.mesh==wheel_mesh else 8.5
		var near=hub.global_position.distance_squared_to(eye)<threshold*threshold
		var mesh=wheel_mesh if near else distant_wheel
		if hub.mesh!=mesh: hub.mesh=mesh

var feet=[]
var loader_wheels=[]
var last_loader_distance=0.
var last_loader_z=0.0
func tire(parent,x,y,z,r):
	if not wheel_mesh:
		wheel_mesh=preload("res://wheel.gd").build()
		distant_wheel=preload("res://wheel.gd").build(true)
	var hub=MeshInstance3D.new()
	parent.add_child(hub)
	hub.mesh=wheel_mesh
	hub.position=Vector3(x,y,z)
	hub.scale=Vector3.ONE*r
	wheels.append(hub)
	all_wheels.append(hub)
	return hub

func rollers(parent,w,l,key):
	if not roller_groups.has(key):
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://roller.gdshader")
		roller_groups[key]=mat
		travel[key]=0.0
	shape(parent,Vector3(0,-.17,0),Vector3(w,.22,l),STEEL)
	for j in [-1,1]:
		shape(parent,Vector3(j*(w/2-.06),-.075,0),Vector3(.12,.15,l),SILVER)
		shape(parent,Vector3(0,-.17,j*(l/2)),Vector3(w,.18,.045),AMBER)
	for j in int(l/.23):
		var roller=shape(parent,Vector3(0,-.065,-l/2+.12+j*.23),Vector3(.13,w-.32,.13),SILVER,"round")
		roller.rotation.z=PI/2
		roller.material_override=roller_groups[key]
	for x in [-.86,0,.86]:
		shape(parent,Vector3(x,-.06,0),Vector3(.08,.09,l),DARK)

func build_tug():
	tug=group(self)
	shape(tug,Vector3(0,.57,0),Vector3(2.94,.65,1.65),AMBER)
	shape(tug,Vector3(-.83,.98,0),Vector3(1.26,.28,1.61),ORANGE)
	shape(tug,Vector3(1.16,1.01,0),Vector3(.53,.32,1.61),INK)
	shape(tug,Vector3(.18,1.03,0),Vector3(.51,.21,.92),DARK)
	shape(tug,Vector3(-.15,1.32,0),Vector3(.16,.66,.92),BLACK).rotation.z=.14
	shape(tug,Vector3(.56,2.062,0),Vector3(1.91,.064,1.78),INK)
	shape(tug,Vector3(.56,2.11,0),Vector3(1.89,.043,1.77),WHITE)
	shape(tug,Vector3(.32,2.15,0),Vector3(.25,.063,.25),BLACK,"round")
	shape(tug,Vector3(-.821,1.14,0),Vector3(1.14,.05,1.53),DARK)
	for j in 12:
		shape(tug,Vector3(-1.31+j*.085,1.172,0),Vector3(.059,.017,1.27),STEEL)
	shape(tug,Vector3(-1.524,.41,0),Vector3(.24,.23,.24),STEEL)
	shape(tug,Vector3(-1.609,.45,0),Vector3(.094,.31,.094),AMBER,"round")
	shape(tug,Vector3(1.514,.455,0),Vector3(.06,.074,1.61),STEEL)
	shape(tug,Vector3(1.49,.795,0),Vector3(.051,.17,.58),INK)
	label(tug,"ASTER",Vector3(1.519,.793,0),.094,WHITE,PI/2)
	var pane=shape(tug,Vector3(1.271,1.59,0),Vector3(.014,.87,1.473),STEEL)
	pane.rotation.z=.068
	windscreen.shader=preload("res://windscreen.gdshader")
	pane.material_override=windscreen
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var motor=group(tug,Vector3(1.319,1.177,-.19))
	motor.rotation.z=.068
	wiper=group(motor)
	bar(wiper,Vector3.ZERO,Vector3(.013,.016,.48),.014,BLACK)
	bar(wiper,Vector3(.013,.016,.48),Vector3(0,0,.5),.022,STEEL)
	shape(wiper,Vector3(0,0,.492),Vector3(.017,.021,.605),BLACK)
	shape(wiper,Vector3(.009,.001,.492),Vector3(.013,.009,.396),STEEL)
	for s in [-1,1]:
		shape(tug,Vector3(.05,.48,.855*s),Vector3(.771,.09,.246),DARK)
		for j in 9:
			shape(tug,Vector3(-.264+j*.078,.535,.91*s),Vector3(.037,.019,.138),SILVER)
		bar(tug,Vector3(-.33,1.24,.88*s),Vector3(-.33,1.76,.88*s),.038,AMBER)
		for h in [1.24,1.76]:
			bar(tug,Vector3(-.33,h,.88*s),Vector3(-.33,h,.757*s),.039,AMBER)
		for x in [-.28,1.29]:
			shape(tug,Vector3(x,1.991,.865*s),Vector3(.126,.064,.044),"ffa933+")
		for x in [-.96,.98]:
			for k in [-1,1]:
				bar(tug,Vector3(x+.47*k,.84,.82*s),Vector3(x+.371*k,.964,.82*s),.089,STEEL)
			shape(tug,Vector3(x,.925,.863*s),Vector3(.78,.016,.207),SILVER)
			for j in 5:
				shape(tug,Vector3(x-.31+j*.155,.876,.98*s),Vector3(.093,.049,.016),WHITE if j%2==0 else ORANGE)
			var pivot=group(tug,Vector3(x,0,s*.77))
			running_gear[0].append(tire(pivot,0,.405,0,.405))
			if x>0: driver_wheels.append(pivot)
			shape(tug,Vector3(x,.87,s*.78),Vector3(.98,.09,.39),INK)
		for x in [-.29,1.31]:
			bar(tug,Vector3(x,.89,.766*s),Vector3(x-.08,2.07,.766*s),.078,INK)
		for j in 5:
			shape(tug,Vector3(-1.22+j*.145,1,s*.814),Vector3(.079,.16,.025),DARK)
		shape(tug,Vector3(1.05,1.69,.97*s),Vector3(.082,.35,.21),BLACK)
		shape(tug,Vector3(.999,1.69,.97*s),Vector3(.014,.31,.17),STEEL)
		bar(tug,Vector3(1.25,1.55,.77*s),Vector3(1.05,1.62,.97*s),.028,DARK)
		for j in 6:
			shape(tug,Vector3(1.48,.47+j*.047,s*.23),Vector3(.028,.026,.45),BLACK)
		shape(tug,Vector3(-1.48,.34,s*.41),Vector3(.12,.12,.74),BLACK)
		shape(tug,Vector3(1.49,.34,s*.41),Vector3(.12,.12,.74),BLACK)
		label(tug,"T  14",Vector3(.05,.63,.836*s),.21,INK,0 if s==1 else PI)
	bar(tug,Vector3(1,1,0),Vector3(.73,1.29,0),.06,BLACK)
	var column=group(tug,Vector3(.73,1.29,0))
	column.rotation.z=.82
	steer_wheel=group(column)
	shape(steer_wheel,Vector3.ZERO,Vector3(.145,.063,.145),DARK,"round")
	instruments.build(self)
	for k in [-1,1]:
		bar(tug,Vector3(.782,1.245,0),Vector3(.74,1.342,.273*k),.021,STEEL)
		shape(tug,Vector3(.74,1.342,.289*k),Vector3(.041,.048,.095),BLACK)
		shape(tug,Vector3(.74,1.342,.325*k),Vector3(.044,.052,.011),AMBER)
	for s in [-1,1]:
		for i in 4:
			shape(tug,Vector3(.841,1.184,s*(.35+.071*i)),Vector3(.079,.065,.05),["387986",TEAL+"+",STEEL,ORANGE][i])
	shape(tug,Vector3(.65,1.11,.46),Vector3(.068,.47,.056),DARK)
	shape(tug,Vector3(.65,1.37,.46),Vector3(.106,.12,.11),ORANGE)
	for j in range(-2,3):
		shape(tug,Vector3(-1.493,.58,j*.16),Vector3(.033,.164,.078),WHITE).rotation.x=.57
	signals.build(self)
	for i in 4:
		var cart=group(self)
		train.append(cart)
		var deck=group(cart,Vector3.UP*.86)
		rollers(deck,3.38,2.59,"cart"+str(i))
		add_latches(deck,"cart"+str(i),1.267)
		shape(cart,Vector3(0,.45,0),Vector3(3.25,.24,2.28),INK)
		for s in [-1,1]:
			for x in [-1.14,1.14]:
				running_gear[i+1].append(tire(cart,x,.29,s*1.07,.29))
				shape(cart,Vector3(x,.611,s*1.14),Vector3(.78,.049,.289),STEEL)
			for k in [-1,1]:
				shape(cart,Vector3(k*.957,.69,s*1.325),Vector3(.974,.071,.016),WHITE)
				for j in 3:
					shape(cart,Vector3(k*(.58+.32*j),.69,s*1.336),Vector3(.143,.074,.016),ORANGE)
				shape(cart,Vector3(k*1.569,.69,s*1.325),Vector3(.091,.086,.024),"c83c16+")
			label(cart,"0"+str(i+1),Vector3(0,.68,1.328*s),.19,BLACK,0 if s==1 else PI)
		tethers.append(shape(self,Vector3.ZERO,Vector3(1,.12,.18),AMBER))
		for k in [-1,1]:
			bar(cart,Vector3(1.44,.43,k*.66),Vector3(1.87,.43,0),.117,INK)
		shape(cart,Vector3(-1.67,.43,0),Vector3(.24,.17,.22),STEEL)

var weather="Night"
var rain=MultiMeshInstance3D.new()
var tracks=preload("res://tracks.gd").new()
var spray=preload("res://spray.gd").new()
var rain_mat=ShaderMaterial.new()
var economy=false

func update_rain_density():
	var count=4200 if weather=="Storm" else 2400
	rain.multimesh.visible_instance_count=count >> 1 if economy else count

func build_rain():
	var drops=MultiMesh.new()
	drops.transform_format=MultiMesh.TRANSFORM_3D
	drops.mesh=QuadMesh.new()
	drops.instance_count=4200
	drops.custom_aabb=AABB(Vector3(-120,-20,-120),Vector3(240,120,240))
	rain.multimesh=drops
	rain_mat.shader=preload("res://rain.gdshader")
	rain.material_override=rain_mat
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.visible=false
	add_child(rain)

var placards=[]
var tickets=[]
var wrapping=[]
func ticket_text(s,i):
	return "%s   /   %s\n%d KG"%[s.IDS[i],s.SLOTS[s.BAYS[i]-1],s.KG[i]]

func set_flight(s):
	for i in tickets.size():
		tickets[i].set_shader_parameter("serial",float(s.IDS[i].right(3)))
		tickets[i].set_shader_parameter("kind",float(s.packs[i]))
	for item in wrapping:
		var kind=s.packs[item[1]]
		item[0].set_shader_parameter("kind",kind)
		var color=[item[2],"5e7c94","b5cbd0"][kind]
		item[0].set_shader_parameter("fabric",Color(color))
	for item in placards:
		item[0].text=ticket_text(s,item[1]) if item[2] else s.IDS[item[1]]
	aircraft[0].visible=not s.atlas
	aircraft[1].visible=s.atlas
	door_rig.skin.set_shader_parameter("paint",Color("d2e7e7" if s.atlas else "ecf1f4"))
	serial.text="N044AX" if s.atlas else "N763AX"
	door_plate.text="AT44  /  AX" if s.atlas else "763  /  AX"
	weather=s.weather
	rain.visible=s.wet()
	update_rain_density()
	rain_mat.set_shader_parameter("storm",float(weather=="Storm"))
	ground.set_shader_parameter("rain",float(s.wet()))
	set_day(s.weather in ["Day","Dawn","Mist"])

func pallet(i,s):
	var g=group(self)
	units.append(g)
	var hue=ORANGE if i<3 else TEAL
	var ticket=ShaderMaterial.new()
	ticket.shader=preload("res://ticket.gdshader")
	ticket.set_shader_parameter("ink",Color(hue))
	tickets.append(ticket)
	shape(g,Vector3(0,.042,0),Vector3(3.18,.084,2.44),SILVER)
	var h=[1.55,1.36,1.65,1.56,1.45,1.23][i]
	var col=["b6a189","768694","c3ac91","688193","af9773","849195"][i]
	for x in [-.745,.745]:
		for z in [-.558,.558]:
			var load_box=shape(g,Vector3(x,.092+h/2,z),Vector3(1.48,h,1.102),col)
			var wrap=ShaderMaterial.new()
			wrap.shader=preload("res://freight.gdshader")
			wrap.set_shader_parameter("fabric",Color(col))
			wrap.set_shader_parameter("variation",float(i)+x+z)
			wrapping.append([wrap,i,col])
			load_box.material_override=wrap
	for j in 7:
		var x=-1.45+j*.483
		shape(g,Vector3(x,h+.1,0),Vector3(.04,.035,2.29),DARK)
		for k in [-1,1]:
			shape(g,Vector3(x,.09+h/2,k*1.13),Vector3(.042,h+.06,.035),DARK)
	for j in 5:
		var z=-1.06+j*.53
		shape(g,Vector3(0,h+.105,z),Vector3(3.04,.041,.038),DARK)
		for k in [-1,1]:
			shape(g,Vector3(k*1.503,.09+h/2,z),Vector3(.038,h+.06,.04),DARK)
	for k in [-1,1]:
		var y=.12+h*.58
		shape(g,Vector3(0,y,k*1.158),Vector3(3.025,.285,.033),hue)
		shape(g,Vector3(k*1.521,y,0),Vector3(.032,.285,2.335),hue)
		placards.append([label(g,s.IDS[i],Vector3(k*1.548,y,0),.199,BLACK,k*PI/2),i,false])
		placards.append([label(g,s.IDS[i],Vector3(0,y,k*1.184),.2,BLACK,0 if k==1 else PI),i,false])
		var paper=QuadMesh.new()
		paper.size=Vector2(.458,.278)
		paper.material=ticket
		var tag=MeshInstance3D.new()
		tag.mesh=paper
		tag.position=Vector3(.735,.433,k*1.171)
		tag.rotation.y=0. if k==1 else PI
		tag.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(tag)
	for k in [-1,1]:
		for j in 6:
			var x=-1.45+j*.483
			var z=k*1.144
			var start=.1 if j%2==0 else h+.086
			var end=h+.086 if j%2==0 else .1
			bar(g,Vector3(x,start,z),Vector3(x+.483,end,z),.019,DARK)
		for j in 4:
			var z=-1.06+j*.53
			var x=k*1.516
			var start=.1 if j%2==0 else h+.086
			var end=h+.086 if j%2==0 else .1
			bar(g,Vector3(x,start,z),Vector3(x,end,z+.53),.019,DARK)
		for j in 2:
			var y=.1+(j+1)*h/3
			shape(g,Vector3(0,y,k*1.14),Vector3(3.05,.024,.018),DARK)
			shape(g,Vector3(k*1.512,y,0),Vector3(.022,.024,2.29),DARK)
		for x in [-1.44,0,1.44]:
			shape(g,Vector3(x,.135,k*1.151),Vector3(.094,.1,.052),STEEL)
		var print_label=label(g,ticket_text(s,i),Vector3(.735-.062*k,.459,k*1.175),.043,INK,0 if k==1 else PI)
		print_label.visibility_range_end=10.
		placards.append([print_label,i,true])

# Each set of pins belongs to a deck. The moving unit only carries
# its pallet, cases and straps. The same air bay serves two units.
func latch_key(s,i):
	var location=s.places[i]
	if location=="air": return "air"+str(s.BAYS[i]-1)
	if location in ["cart","rack","store"]: return location+str(i%3)
	return location

func add_latches(parent,key,width):
	var stop=group(parent)
	platform_stops[key]=stop
	for k in [-1,1]:
		for x in [-1.25,1.25]:
			shape(stop,Vector3(x,.046,k*width),Vector3(.224,.144,.061),AMBER)
			shape(stop,Vector3(x,.119,k*width),Vector3(.155,.021,.06),INK)
			shape(stop,Vector3(x,.056,k*(width+.032)),Vector3(.094,.024,.005),WHITE)
	batch_rigid(stop)

func update_latches(s,dt):
	raised_stops.clear()
	for i in 6:
		if s.locks[i]: raised_stops[latch_key(s,i)]=true
	for name in platform_stops:
		var stop=platform_stops[name]
		var target=0. if raised_stops.has(name) else -.16
		stop.position.y=target if dt==0. else move_toward(stop.position.y,target,dt*1.65)
		stop.visible=stop.position.y>-.14

func build_loader():
	base=group(self)
	shape(base,Vector3(0,.35,6.55),Vector3(3.41,.42,7.52),ORANGE)
	for s in [-1,1]:
		for z in [3.47,4.32,8.79,9.64]:
			var wheel=group(base,Vector3(s*1.55,0,z))
			wheel.rotation.y=PI/2
			tire(wheel,0,.39,0,.39)
		for z in [5.37,7.64]:
			shape(base,Vector3(s*1.68,.519,z),Vector3(.28,.36,.27),STEEL)
			shape(base,Vector3(s*1.68,.364,z),Vector3(.30,.08,.29),INK)
			var foot=group(base,Vector3(s*1.68,0,z))
			feet.append(foot)
			shape(foot,Vector3(0,.245,0),Vector3(.153,.36,.153),SILVER,"round")
			shape(foot,Vector3(0,.092,0),Vector3(.32,.07,.32),AMBER)
			shape(foot,Vector3(0,.035,0),Vector3(.42,.07,.42),BLACK)
	loader_wheels=wheels.duplicate()
	wheels.clear()
	for i in 2:
		var z=[4.35,8.45][i]
		var length=[3.65,4.03][i]
		var stage=group(base,Vector3(0,4.32,z))
		stages.append(stage)
		var key="bridge" if i==0 else "lift"
		rollers(stage,3.62,length,key)
		add_latches(stage,key,1.31)
		for s in [-1,1]:
			shape(stage,Vector3(s*1.79,-.25,0),Vector3(.115,.34,length),ORANGE)
			shape(stage,Vector3(s*1.86,-.21,0),Vector3(.035,.09,length-.18),WHITE)
			for k in [-1,1]:
				var arm=shape(base,Vector3.ZERO,Vector3(.123,.14,length-.47),AMBER)
				var upper=shape(base,Vector3.ZERO,arm.scale,AMBER)
				arms.append([arm,i,z,s,k,length-.47,upper])
				var hinge=shape(base,Vector3.ZERO,Vector3(.195,.382,.195),STEEL,"round")
				hinge.rotation.z=PI/2
				links.append(hinge)
				var pin=shape(base,Vector3.ZERO,Vector3(.215,.33,.215),DARK,"round")
				pin.rotation.z=PI/2
				pivots.append(pin)
				cylinders.append(shape(base,Vector3.ZERO,Vector3(.094,1,.094),SILVER if k>0 else INK,"round"))
				if i==0:
					shape(stage,Vector3(1.76*s,.52,1.63*k),Vector3(.045,1.04,.045),AMBER)
			if i==0:
				for h in [.56,1.02]:
					shape(stage,Vector3(1.76*s,h,0),Vector3(.055,.055,3.37),AMBER)
		if i==0:
			shape(stage,Vector3(2.18,-.14,.31),Vector3(.86,.24,2.45),INK)
			shape(stage,Vector3(2.21,.46,-.51),Vector3(.79,.93,.52),ORANGE)
			shape(stage,Vector3(2.21,.98,-.51),Vector3(.8,.13,.55),INK)
			for k in [-.79,1.43]:
				shape(stage,Vector3(2.54,.51,k),Vector3(.05,1.06,.05),AMBER)
			shape(stage,Vector3(2.54,1.04,.32),Vector3(.05,.06,2.29),AMBER)
	station.build(self)
	for z in [-.56,.47]:
		shape(stages[0],Vector3(2.51,1.19,z),Vector3(.041,.37,.041),BLACK,"round")
		shape(stages[0],Vector3(2.51,1.388,z),Vector3(.093,.11,.093),ORANGE,"round")
	for side in [-1,1]:
		for z in [4.35,8.45]:
			shape(base,Vector3(side*1.38,.516,z),Vector3(.41,.094,3.65),DARK)
			for k in [-1,1]:
				shape(base,Vector3(side*1.38+k*.174,.56,z),Vector3(.034,.061,3.65),SILVER)
			for k in 7:
				shape(base,Vector3(side*1.711,.365,z-1.46+.47*k),Vector3(.022,.172,.11),INK).rotation.x=-.44
		for k in 5:
			shape(stages[1],Vector3(side*1.87,-.21,-1.48+k*.294),Vector3(.025,.092,.145),ORANGE)
		for i in 4:
			shape(base,Vector3(side*.53,.567,6.91+.78*i),Vector3(.95,.068,.66),STEEL)
			for k in 5:
				shape(base,Vector3(side*.53,.61,6.71+.78*i+.094*k),Vector3(.81,.019,.052),DARK)
		shape(base,Vector3(side*1.14,.355,10.328),Vector3(.52,.213,.057),BLACK)
		shape(base,Vector3(side*1.14,.354,10.365),Vector3(.387,.128,.021),"ff4721+")
		halo(base,Vector3(side*1.14,.354,10.417),1.58,"ff481a",1.6)
		var work=flood(Vector3.ZERO,"ff913b",4.8,4.9)
		work.reparent(base,false)
		work.position=Vector3(side*1.84,1.23,8.2)
	shape(base,Vector3(0,.82,4.34),Vector3(1.86,.58,2.3),INK)
	# Keep the power pack and its service panels between the ram lanes.
	for side in [-1,1]:
		shape(base,Vector3(.934*side,.836,4.34),Vector3(.02,.462,2.16),STEEL)
		shape(base,Vector3(.95*side,.836,4.61),Vector3(.023,.416,1.06),INK)
		label(base,"L30  /  07",Vector3(.97*side,.836,4.61),.17,WHITE,side*PI/2)
		for j in 5:
			shape(base,Vector3(.953*side,.702+j*.067,3.718),Vector3(.021,.032,.523),BLACK)
		shape(base,Vector3(.947*side,.82,5.282),Vector3(.027,.272,.136),AMBER)
		shape(base,Vector3(.78*side,1.132,4.34),Vector3(.034,.044,2.21),SILVER)
	for j in 2:
		shape(base,Vector3(0,1.121,3.824+j*1.04),Vector3(1.43,.027,.91),DARK)
		for k in 9:
			shape(base,Vector3(0,1.143,3.47+j*1.04+k*.087),Vector3(1.28,.022,.041),STEEL)

func flood(p,col,power,reach):
	var light=OmniLight3D.new()
	add_child(light)
	light.position=p
	light.omni_range=reach
	light.light_color=Color(col)
	light.light_energy=power*.16
	lamps.append(light)
	return light

func airport():
	var floor_mesh=shape(self,Vector3(0,-.1,0),Vector3(450,.2,450),DARK)
	ground=ShaderMaterial.new()
	ground.shader=preload("res://apron.gdshader")
	floor_mesh.material_override=ground
	floor_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in [-1,1]:
		shape(self,Vector3(-5,.009,12+s*1.7),Vector3(88,.014,.082),WHITE)
		for j in range(-10,9):
			shape(self,Vector3(j*4,.012,12+s*1.36),Vector3(.084,.015,.75),AMBER)
	for j in range(-12,10):
		shape(self,Vector3(j*4,.011,12),Vector3(1.47,.017,.095),AMBER)
	for x in [-2.82,2.82]:
		shape(self,Vector3(x,.01,6.4),Vector3(.105,.014,7.59),ORANGE)
	for i in 3:
		for z in [8,16]:
			var platform=group(self,Vector3(-26-i*4,.86,z))
			var key=("rack" if z==8 else "store")+str(i)
			rollers(platform,3.58,2.8,key)
			add_latches(platform,key,1.29)
			var extension=group(self,Vector3(-26-i*4,.86,12+(1.995 if z==16 else -1.995)))
			rollers(extension,3.33,1.2,key)
			telescopes[key]=extension
			shape(platform,Vector3(0,-.52,0),Vector3(3.38,.68,2.52),INK)
	shape(self,Vector3(-33,4,23),Vector3(24,8,10),INK)
	shape(self,Vector3(-33,6.53,16),Vector3(24,.32,4.52),STEEL)
	for i in 3:
		var x=-26-i*4
		shape(self,Vector3(x,2.72,17.92),Vector3(3.63,5.45,.18),STEEL)
		for j in 11:
			shape(self,Vector3(x,.15+j*.46,17.82),Vector3(3.62,.038,.04),SILVER)
		for k in [-1,1]:
			shape(self,Vector3(x+1.86*k,2.72,17.74),Vector3(.115,5.61,.27),DARK)
			shape(self,Vector3(x+1.82*k,1.18,17.46),Vector3(.13,2.32,.19),AMBER)
			for h in 5:
				shape(self,Vector3(x+1.82*k,.33+h*.39,17.345),Vector3(.13,.131,.045),BLACK)
		shape(self,Vector3(x,5.91,17.76),Vector3(1.45,.87,.105),DARK)
		label(self,"0"+str(i+1),Vector3(x,5.9,17.68),.81,AMBER,PI)
		shape(self,Vector3(x,6.34,14.53),Vector3(2,.058,.14),"ffdeaf+")
		flood(Vector3(x,5,14),"ffca89",7,9)
	label(self,"ASTER   /   FREIGHT",Vector3(-33,7.26,17.93),.94,WHITE,PI)
	for j in 5:
		var x=-45+j*22
		shape(self,Vector3(x,7.5,-13),Vector3(.24,15,.24),STEEL)
		shape(self,Vector3(x,15,-13),Vector3(3.3,.78,.32),DARK)
		for i in 5:
			shape(self,Vector3(x-1.2+i*.6,15,-12.82),Vector3(.44,.53,.08),"d7edff+")
	var fronts=[group(self),group(self)]
	for j in range(-6,7):
		var trim=fronts[0 if j<0 else 1]
		var x=j*17
		var height=7.45+posmod(j,4)*.64
		shape(self,Vector3(x,height*.5,-54),Vector3(16.8,height,18),STEEL)
		shape(trim,Vector3(x,height,-54),Vector3(17.,.24,18.6),DARK)
		shape(trim,Vector3(x,height-.74,-44.97),Vector3(16.74,.34,.13),INK)
		for dx in [-7.98,7.98]:
			shape(trim,Vector3(x+dx,height*.5,-44.84),Vector3(.36,height,.37),SILVER)
		shape(trim,Vector3(x,4.66,-44.92),Vector3(15,.85,.16),"c89563+" if j%2==0 else "61869c+")
		for k in 9:
			shape(trim,Vector3(x-7.45+k*1.82,4.63,-44.8),Vector3(.21,1.55,.2),DARK)
		shape(trim,Vector3(x,5.25,-44.51),Vector3(16.7,.17,1.23),INK)
		for k in [-1,1]:
			shape(trim,Vector3(x+5*k,2.02,-44.81),Vector3(4.86,4.04,.35),DARK)
			shape(trim,Vector3(x+5*k,1.94,-44.59),Vector3(4.38,3.88,.12),INK)
			for i in range(-1,2):
				shape(trim,Vector3(x+5*k+i*1.35,2.68,-44.49),Vector3(1.13,.35,.08),"805836+" if posmod(j+k,3)==0 else BLACK)
			for side in [-1,1]:
				shape(trim,Vector3(x+5*k+side*2.32,.68,-44.33),Vector3(.23,1.35,.23),AMBER)
			shape(trim,Vector3(x+5*k,3.91,-44.48),Vector3(1.5,.094,.16),"fff2ce+")
		if j%2==0:
			shape(trim,Vector3(x,2.45,-44.85),Vector3(3.89,2.52,.31),INK)
			label(self,"C  %02d"%(j+7),Vector3(x,2.45,-44.61),1.28,WHITE)
		for s in [-1,1]:
			shape(trim,Vector3(x,.14,s*34),Vector3(.19,.23,.19),"267cff+")
	for x in [-31,17,38]:
		shape(self,Vector3(x,7.5,26),Vector3(.23,15,.23),STEEL)
		shape(self,Vector3(x,15,26),Vector3(3,.51,.71),"ffedce+")
		flood(Vector3(x,13,22),"ffdcab",9,31)
	flood(Vector3(-5,9,9),"bddaff",5.1,19)
	flood(Vector3(-8,5,16),"ffc078",7.6,16)
	flood(Vector3(6,6,14),"ffcd87",7.9,14)
	flood(Vector3(1,6.3,1.5),"ffcd84",5,8)
	flood(Vector3(-30,9,6),"bddaff",10,18)

func lighting():
	env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=ShaderMaterial.new()
	env.sky.sky_material.shader=preload("res://sky.gdshader")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("bacfec")
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.84
	env.fog_enabled=true
	env.fog_sky_affect=.09
	var world=WorldEnvironment.new()
	add_child(world)
	world.environment=env
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-47,-34,0)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=55
	set_day(false)

func set_day(on):
	day=on
	if tower.material: tower.material.set_shader_parameter("daylight",float(day))
	for facade in facades.values(): facade.set_shader_parameter("day",float(day))
	env.tonemap_exposure=.65 if day else .84
	env.ambient_light_sky_contribution=0.0 if day else 1.0
	ground.set_shader_parameter("daylight",float(on))
	var sky=env.sky.sky_material
	sky.set_shader_parameter("daylight",float(on))
	scatter.adjust(day,weather,economy)
	for glow in glows: glow.visible=not day or weather=="Dawn"
	env.ambient_light_energy=.19 if day else .21
	env.fog_light_color=Color("bccedd" if day else "29354c")
	env.fog_density=.0018 if day else .006
	sun.light_energy=.33 if day else .17
	sun.light_color=Color("fff1d2" if day else "adcfff")
	var morning=weather=="Dawn" and day
	var haze=weather in ["Mist","Storm"]
	sky.set_shader_parameter("dawn",float(morning))
	sky.set_shader_parameter("overcast",.85 if haze else .48 if weather=="Rain" else 0.)
	sun.rotation_degrees=Vector3(-9.5,128,0) if morning else Vector3(-47,-34,0)
	sky.set_shader_parameter("source_axis",sun.basis.z.normalized())
	# The apron masts use shared emissive panels. Unlit lenses catch daylight.
	for key in ["ffedce+","d7edff+"]:
		var lit=not day or morning
		var lens=paint(key)
		lens.emission_enabled=lit
		lens.albedo_color=Color(key.left(6)) if lit else Color("8291a0")
	if morning:
		sun.light_color=Color("ffad75")
		env.fog_light_color=Color("d6a58d")
		env.fog_density=.006
	if haze:
		env.fog_density=.014 if weather=="Mist" else .013
		env.fog_light_color=Color("b6c1c9" if day else "364356")
		sun.light_energy=.16 if day else .11
	sun.shadow_enabled=not haze and not economy
	for lamp in lamps: lamp.visible=not day or morning

var aircraft=[]
var serial
var door_plate
func add_aircraft(model,proxy,high):
	var display=group(self)
	aircraft.append(display)
	var plane=model.instantiate()
	display.add_child(plane)
	var shadow=proxy.instantiate()
	display.add_child(shadow)
	for k in [-1,1]:
		for j in 3:
			var x=9.5+j*.43
			shape(display,Vector3(x,4.65 if high else 2.32,7.92*k+1.395*k),Vector3(.16,.29,.025),TEAL if high and j==0 else ORANGE if j==0 else INK)
	for child in shadow.find_children("*","MeshInstance3D"):
		child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		for i in child.mesh.get_surface_count():
			var surface=child.mesh.surface_get_material(i)
			if surface: surface.cull_mode=BaseMaterial3D.CULL_DISABLED
	for child in plane.find_children("*","MeshInstance3D"):
		child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in child.mesh.get_surface_count():
			var original=child.mesh.surface_get_material(i)
			original.cull_mode=BaseMaterial3D.CULL_DISABLED
			if original.resource_name=="535e6c":
				var deck=ShaderMaterial.new()
				deck.shader=preload("res://cargo_floor.gdshader")
				child.set_surface_override_material(i,deck)
			if original.resource_name in ["ecf1f4","16304b","ff652e","d2e7e7","134049","32d5b8"]:
				var skin=ShaderMaterial.new()
				skin.shader=preload("res://skin.gdshader")
				skin.set_shader_parameter("paint",Color(original.resource_name))
				child.set_surface_override_material(i,skin)

func build(s):
	add_aircraft(preload("res://freighter.glb"),preload("res://airframe_shadow.glb"),false)
	add_aircraft(preload("res://atlas.glb"),preload("res://atlas_shadow.glb"),true)
	aircraft[1].visible=false
	hatch=group(self,Vector3(0,6.86,1.324))
	door_rig.build(self)
	label(self,"A S T E R",Vector3(8.8,5.43,2.512),1.59,INK)
	label(self,"F R E I G H T",Vector3(17,5.36,2.49),.68,ORANGE)
	serial=label(self,"N763AX",Vector3(24.4,4.77,2.53),.48,INK)
	airport()
	warehouse.build(self)
	build_loader()
	build_tug()
	for i in 3:
		var bay=group(self,s.point(i,"air"))
		bay.rotation.y=-PI/2
		add_latches(bay,"air"+str(i),1.267)
	for i in 6: pallet(i,s)
	detail()
	horizon()
	for p in [Vector3(-2.57,0,7.36),Vector3(-24.41,0,9.28)]:
		var guide=preload("res://marshaller.gd").new()
		guide.build(self,p)
		marshallers.append(guide)
	operators.build(self)
	stand_team.build(self)
	traffic.build(self)
	departure.build(self)
	finish_surfaces()
	build_rain()
	spray.build(self)
	tracks.build(self)
	add_child(scatter)
	scatter.build()
	lighting()
	contacts()
	optimize()

# Derive the four velocity vectors in order down the train. At each
# pivot the lead draw pin and following socket share a velocity.
func turn_wheels(s,dt):
	var curvature=-tan(s.steering*.545)/1.96
	var speed=s.speed
	var yaw=curvature*speed
	var direction=Vector2.from_angle(s.heading)
	for pivot in driver_wheels:
		pivot.rotation.y=atan2(-curvature*1.96,1.-curvature*pivot.position.z)
	for wheel in running_gear[0]:
		var pivot=wheel.get_parent()
		var travel=(speed-yaw*pivot.position.z)/cos(pivot.rotation.y)
		wheel.rotate_z(-travel*dt/wheel.position.y)
	for i in 4:
		var offset=s.rear_pin(i)
		var velocity=direction*speed-direction.orthogonal()*yaw*offset
		direction=Vector2.from_angle(s.angles[i])
		speed=velocity.dot(direction)
		yaw=velocity.dot(direction.orthogonal())/(4.-offset)
		for wheel in running_gear[i+1]:
			var travel=speed-yaw*wheel.position.z
			wheel.rotate_z(-travel*dt/wheel.position.y)

func sync(s,dt,_turn=0.0,brake=false,aim=null):
	traffic.advance(dt)
	departure.advance(dt,day)
	tower.advance(dt)
	spray.update(s,economy)
	tracks.update(s,dt,economy)
	var storm=s.weather=="Storm"
	rain_time=rain_time+dt if rain.visible else 0.
	var sweep=.09
	if rain.visible:
		var phase=fmod(rain_time,1.2 if storm else 2.45)
		sweep+=1.095*(1.-cos(TAU*minf(1.,phase/(1.13 if storm else 1.43))))
	wiper.rotation.x=-sweep
	windscreen.set_shader_parameter("wet",(1. if storm else .67) if rain.visible else 0.)
	windscreen.set_shader_parameter("cycle",rain_time)
	windscreen.set_shader_parameter("sweep",sweep)
	var steering=s.steering
	steer_wheel.rotation.y=steering*3.61
	turn_wheels(s,dt)
	signals.sync(self,s,brake,dt)
	instruments.sync(s,brake,aim)
	station.sync(s)
	tug.position=s.xyz(s.tug,0)
	tug.rotation.y=-s.heading
	if rain.visible:
		rain_mat.set_shader_parameter("tug",s.tug)
		rain_mat.set_shader_parameter("heading",s.heading)
	ground.set_shader_parameter("tug",Vector3(s.tug.x,s.tug.y,s.heading))
	ground.set_shader_parameter("deck_height",s.bridge)
	for i in 4:
		train[i].position=s.xyz(s.carts[i],0)
		train[i].rotation.y=-s.angles[i]
	var loader_travel=s.loader.y-last_loader_z
	if s.loader_driving: loader_travel=last_loader_distance-s.loader_distance
	for wheel in loader_wheels:
		var bogie=wheel.get_parent()
		var side=1.+s.loader_turn*bogie.position.x/10.
		var spin=atan2(s.loader_turn*(preload("res://approach.gd").REAR-bogie.position.z)/10.,side) if bogie.position.z<5. else 0.
		bogie.rotation.y=PI/2+spin
		wheel.rotate_z(loader_travel*side/cos(spin)/wheel.position.y)
	last_loader_z=s.loader.y
	last_loader_distance=s.loader_distance
	base.rotation.y=s.loader_yaw
	var pivot=Vector3(0,0,6.555)
	base.position=s.xyz(s.loader,0)+pivot-base.basis*pivot
	var warm=base.to_global(Vector3(1.74,0.,6.02))
	var cool=base.to_global(Vector3(-1.74,0.,6.02))
	ground.set_shader_parameter("platform_lights",Vector4(warm.x,warm.z,cool.x,cool.z))
	for foot in feet: foot.position.y=.187*(1.-s.support())
	hatch.rotation.x=-s.door*1.18
	door_rig.sync()
	operators.sync(s,dt)
	stand_team.sync(s)
	stages[0].position.y=s.bridge
	stages[1].position.y=s.lift
	for index in arms.size():
		var arm=arms[index]
		# Two tiers of rigid beams. As the deck rises the shoes slide
		# toward the centre of the rails. Each cross has a fixed length.
		var h=stages[arm[1]].position.y-.78
		var rise=h*.5
		var span=sqrt(arm[5]*arm[5]-rise*rise)
		var theta=atan2(rise,span)
		for tier in 2:
			var node=arm[0] if tier==0 else arm[6]
			node.position=Vector3(arm[3]*(1.38+.079*arm[4]),.49+rise*(tier+.5),arm[2])
			node.rotation.x=arm[4]*theta
		pivots[index].position=Vector3(arm[3]*1.38,.49+rise*(1.+arm[4]*.5),arm[2])
		links[index].position=Vector3(arm[3]*1.38,.49+rise,arm[2]+arm[4]*span*.5)
		var ram=cylinders[index]
		var bottom=Vector3(arm[3]*1.1,.51,arm[2]-1.45)
		var top=Vector3(arm[3]*1.1,.49+rise,arm[2]+span*.5)
		var segment=(top-bottom)*.5
		ram.position=bottom+segment*(.5 if arm[4]<0 else 1.5)
		ram.scale=Vector3(.15 if arm[4]<0 else .089,segment.length(),.15 if arm[4]<0 else .089)
		ram.quaternion=Quaternion(Vector3.UP,segment.normalized())
	for i in 4:
		var lead=tug if i==0 else train[i-1]
		var a=lead.position-lead.basis.x*s.rear_pin(i)+Vector3.UP*.43
		var b=train[i].position+train[i].basis.x*1.76+Vector3.UP*.43
		tethers[i].position=(a+b)/2
		tethers[i].scale.x=a.distance_to(b)+.16
		tethers[i].quaternion=Quaternion(Vector3.RIGHT,(a-b).normalized())
	update_latches(s,dt)
	warehouse.sync(s)
	for deck in telescopes.values(): deck.visible=false
	if s.busy=="rollers":
		var i=s.moving
		var z=s.pose(i).z
		if active_unit!=i:
			active_unit=i
			previous_z=s.point(i,s.places[i]).z
		for location in [s.places[i],s.destination]:
			var key=location+str(i%3) if location in ["rack","store","cart"] else location
			if roller_groups.has(key):
				travel[key]+=z-previous_z
				roller_groups[key].set_shader_parameter("distance_m",travel[key])
			if telescopes.has(key):
				var telescope=telescopes[key]
				var deployment=smoothstep(0,.16,minf(s.progress,1.0-s.progress))
				telescope.visible=deployment>.01
				telescope.scale.z=maxf(.01,deployment)
				telescope.position.z=12+(2.6-.6*deployment)*(1 if location=="store" else -1)
		previous_z=z
	else: active_unit=-1
	for i in 6:
		var p=s.pose(i)
		units[i].position=Vector3(p.x,p.y,p.z)
		units[i].rotation.y=-p.w

func shade(parent,x,z,w,l):
	var blob=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(w,l)
	var shader=ShaderMaterial.new()
	shader.shader=preload("res://contact.gdshader")
	plane.material=shader
	blob.mesh=plane
	blob.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(blob)
	blob.position=Vector3(x,.032,z)

func contacts():
	shade(tug,0,0,4.4,2.53)
	for cart in train: shade(cart,0,0,4.5,3.33)
	shade(base,0,6.5,5.4,10.5)
	shade(self,-7.25,0,2.1,1.9)
	shade(self,11,0,55,7)
	for k in [-1,1]:
		shade(self,15.53,k*4.65,5.5,3.4)
		shade(self,9,k*7.92,7.35,4.67)

var departure=preload("res://air_traffic.gd").new()
var traffic=preload("res://traffic.gd").new()
var facades={}
var markings={}
func finish_surfaces():
	for child in get_children():
		if not child is MeshInstance3D or not child.mesh is BoxMesh or child.material_override: continue
		var albedo=child.mesh.material.albedo_color
		if child.position.y<=.026 and child.scale.y<.045:
			if not markings.has(albedo):
				var material=ShaderMaterial.new()
				material.shader=preload("res://linepaint.gdshader")
				material.set_shader_parameter("paint",albedo)
				markings[albedo]=material
			child.material_override=markings[albedo]
		elif child.scale.y>=5 and minf(child.scale.x,child.scale.z)>4:
			var office=child.position.z< -58 or child.position.z>48 or child.position.x>59
			var key=[albedo,office]
			if not facades.has(key):
				var material=ShaderMaterial.new()
				material.shader=preload("res://apron_building.gdshader")
				material.set_shader_parameter("color",albedo)
				material.set_shader_parameter("offices",float(office))
				facades[key]=material
			child.material_override=facades[key]

var glows=[]
func halo(parent,p,diameter,col,amount=1.0):
	var obj=MeshInstance3D.new()
	var q=QuadMesh.new()
	var m=ShaderMaterial.new()
	m.shader=preload("res://halo.gdshader")
	m.set_shader_parameter("tint",Color(col))
	m.set_shader_parameter("amount",amount)
	q.material=m
	obj.mesh=q
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	obj.position=p
	obj.scale=Vector3.ONE*diameter
	glows.append(obj)
	return obj

func detail():
	for j in 5:
		var x=-45+j*22
		halo(self,Vector3(x,15,-12.4),12,"badcff",1.5)
		shape(self,Vector3(x,15.69,-13),Vector3(.18,.2,.18),"ff341d+")
		halo(self,Vector3(x,15.78,-13),2.2,"ff3322",1.4)
	for x in [-31,17,38]: halo(self,Vector3(x,15,25.42),13,"ffbd73",1.8)
	for i in 3:
		halo(self,Vector3(-26-i*4,6.23,14.43),5.5,"ffc880",1.5)
	for k in [-1,1]:
		var chock=group(self)
		chock_set.append(chock)
		for j in 3:
			var p=Vector3(-7.25+.64*k,.12,.3*(j-1))
			shape(chock,p,Vector3(.35,.24,.28),AMBER).rotation.z=k*.38
		var lamp=Vector3(k*1.74,1.1,1.67)
		shape(stages[0],lamp,Vector3(.23,.12,.13),"edfbff+")
		halo(stages[0],lamp+Vector3(0,0,.08),1.85,"aee5ff")
		var light=flood(Vector3.ZERO,"ffd28d" if k>0 else "b6dcff",6,5)
		light.reparent(stages[0],false)
		light.position=lamp+Vector3(0,.04,.17)
		halo(tug,Vector3(1.552,.758,.56*k),1.72,"ffdb9e",2)
		var spot=SpotLight3D.new()
		tug.add_child(spot)
		spot.position=Vector3(1.55,.758,.56*k)
		spot.rotation_degrees=Vector3(-10,-90,0)
		spot.spot_range=10
		spot.spot_angle=28
		spot.light_color=Color("ffe2ba")
		spot.light_energy=2.5
		lamps.append(spot)
		for z in [2.92,5.78,6.86,10.14]:
			shape(base,Vector3(1.72*k,.475,z),Vector3(.047,.089,.19),"ff8e1b+")
			halo(base,Vector3(1.77*k,.48,z),1.4,"ff7118",1.6)
		for j in 9:
			var z=3.18+j*.78
			shape(self,Vector3(2.98*k,.021,z),Vector3(.38,.013,.095),AMBER).rotation.y=k*.7
		for j in 7:
			var z=4.7+j*.24
			shape(base,Vector3(k*1.638,.86,z),Vector3(.032,.325,.102),BLACK)
		for j in range(4 if k==1 else 0):
			var x=4*j-1.75
			shape(self,Vector3(x,.013,14.23),Vector3(2.92,.012,.091),WHITE)
		for j in 4:
			var p=Vector3(-3.62-k*1.12,.0,4.26+j*1.25)
			if k==1: continue
			var stand=group(self)
			cone_set.append(stand)
			shape(stand,p+Vector3.UP*.044,Vector3(.39,.08,.39),BLACK)
			var cone=MeshInstance3D.new()
			var mesh=CylinderMesh.new()
			mesh.height=.57
			mesh.bottom_radius=.149
			mesh.top_radius=.029
			mesh.material=paint(ORANGE)
			cone.mesh=mesh
			stand.add_child(cone)
			cone.position=p+Vector3.UP*.357
			shape(stand,p+Vector3.UP*.401,Vector3(.179,.09,.179),WHITE,"round")
	door_plate=label(self,"763  /  AX",Vector3(-4.3,4.13,2.5),.28,INK)
	for x in [-5.32,-4.22]:
		for i in 8:
			var t=-.012+i*.076
			var p=Vector3(x,4.56+sin(t)*2.705,cos(t)*2.515)
			var q=Vector3(x,4.56+sin(t+.076)*2.705,cos(t+.076)*2.515)
			bar(self,p,q,.027,STEEL)
	for t in [-.012,.596]:
		shape(self,Vector3(-4.77,4.56+sin(t)*2.705,cos(t)*2.515),Vector3(1.12,.029,.032),STEEL)
	shape(self,Vector3(-4.77,5.64,2.32),Vector3(.34,.39,.038),INK).rotation.x=-.44
	shape(self,Vector3(-4.43,5.1,2.48),Vector3(.2,.034,.053),STEEL)
	shape(self,Vector3(-4.43,5.03,2.49),Vector3(.21,.04,.042),ORANGE)
	# Continuous overhead light channels and structural ribs sit behind the
	# load envelope. Leave the door side of the opening clear.
	for k in [-1,1]:
		shape(self,Vector3(9.69,6.849,1.17*k),Vector3(28.84,.086,.17),STEEL)
		shape(self,Vector3(9.69,6.58,1.5*k),Vector3(28.84,.12,.107),SILVER)
		shape(self,Vector3(9.71,6.704,1.34*k),Vector3(28.8,.065,.052),DARK)
	for j in 20:
		var x=-4.0+j*1.52
		for k in [-1,1]:
			var start=1.04 if k>0 and absf(x)<1.74 else -.085
			var last=Vector3(x,4.56+2.55*sin(start),k*2.38*cos(start))
			for i in range(1,9):
				var a=lerpf(start,PI/2,i/8.)
				var end=Vector3(x,4.56+2.55*sin(a),k*2.38*cos(a))
				bar(self,last,end,.047,SILVER)
				last=end
	for k in [-1,1]:
		shape(self,Vector3(10.96,4.342,k*2.22),Vector3(18.1,.089,.109),STEEL)
		for i in 3:
			var x=3.1+i*2.6
			shape(self,Vector3(x,5.77,k*2.086),Vector3(.68,.38,.047),INK)
			label(self,["A","B","C"][i],Vector3(x,5.77,k*2.053),.32,WHITE,PI if k>0 else 0.)
	for i in 24:
		var x=-3.86+i*1.16
		for k in [-1,1]:
			shape(self,Vector3(x,6.795,k*1.17),Vector3(.82,.043,.091),"fff1c6+")
	halo(self,Vector3(-1,6.76,1.24),1.52,"ffca72")
	for j in range(-12,13):
		var x=7*j
		var h=3.6+absf(sin(j*17.6))*6.7
		shape(self,Vector3(x,h/2,58),Vector3(6.8,h,14),INK)
		for i in 5:
			shape(self,Vector3(x+i-2,h-.83,50.97),Vector3(.56,.4,.04),"ffe5ad+" if (j+i)%3 else DARK)

# Combine repeated rigid components per assembly. Dynamic nodes keep their
# individual transforms. Restrict the world batches by sector for culling.
func batch_rigid(parent,skip=[]):
	var batches={}
	for child in parent.get_children():
		if not child is MeshInstance3D or child in skip: continue
		if not child.mesh is BoxMesh and not child.mesh is CylinderMesh: continue
		var sector=Vector2i.ZERO
		if parent==self: sector=Vector2i(floor(child.position.x/26),floor(child.position.z/26))
		var tinted=child.material_override==null and tint_lookup.has(child.mesh)
		var key=[tint_lookup[child.mesh] if tinted else child.mesh,child.material_override,child.cast_shadow,sector,tinted]
		if not batches.has(key): batches[key]=[]
		batches[key].append(child)
	for key in batches:
		var parts=batches[key]
		if parts.size()<2: continue
		var bundle=MultiMeshInstance3D.new()
		var instances=MultiMesh.new()
		instances.transform_format=MultiMesh.TRANSFORM_3D
		instances.mesh=key[0]
		instances.use_colors=key[4]
		instances.instance_count=parts.size()
		for j in parts.size():
			instances.set_instance_transform(j,parts[j].transform)
			if key[4]: instances.set_instance_color(j,parts[j].mesh.material.albedo_color)
			parts[j].free()
		bundle.multimesh=instances
		bundle.material_override=key[1]
		bundle.cast_shadow=key[2]
		parent.add_child(bundle)

func optimize():
	batch_rigid(self,tethers)
	batch_rigid(tug,[signals.beacon]+signals.stops+signals.reverse)
	batch_rigid(steer_wheel)
	batch_rigid(hatch)
	var moving_parts=links+pivots+cylinders
	for arm in arms: moving_parts.append_array([arm[0],arm[6]])
	batch_rigid(base,moving_parts)
	for parent in units+stages+train:
		batch_rigid(parent,wheels+station.keys)
	for cart in train:
		for part in cart.get_children():
			if part.get_class()=="Node3D" and not part in wheels: batch_rigid(part)
	for child in get_children():
		if child.get_class()=="Node3D" and child not in [tug,hatch,base] and child not in units and child not in train:
			batch_rigid(child)

func horizon():
	# Airport service buildings with geometric rooflines, taxiway lights
	# and a control tower set beyond the cargo stand.
	for j in range(-7,9):
		var x=j*13.5
		var z=-65.0-abs(sin(j*4.22))*18
		var h=9.0+abs(sin(j*8.43))*9
		shape(self,Vector3(x,h/2,z),Vector3(13.4,h,15),DARK if j%3 else STEEL)
		shape(self,Vector3(x,h+.12,z),Vector3(13.7,.28,15.5),INK)
		for k in range(-4,5):
			shape(self,Vector3(x+k*1.35,h-1.38,z+7.56),Vector3(.83,.59,.08),"86613d+" if (j+k)%4==0 else INK)
		if j%2==0:
			shape(self,Vector3(x,h+1,z),Vector3(5.6,1.8,3.43),STEEL)
			shape(self,Vector3(x,h+2.02,z),Vector3(.17,.23,.17),"ff4127+")
	for k in range(-9,10):
		for z in [-24,38]:
			var x=5.8*k
			shape(self,Vector3(x,.078,z),Vector3(.18,.142,.18),"2c72ff+")
			if k%2==0: halo(self,Vector3(x,.21,z),1.76,"397cff",2.2)
	tower.build(self)
	for i in range(-9,10):
		var p=Vector3(68,0,i*5.34)
		var h=7.7+sin(i*.75)*1.28
		shape(self,p+Vector3.UP*h/2,Vector3(15,h,5.31),INK)
		shape(self,p+Vector3(-7.576,h-.5,0),Vector3(.23,.36,5.27),STEEL)
		shape(self,p+Vector3(-7.576,h-1.6,0),Vector3(.23,.41,4.89),"afcaeb+" if i%2 else "efbf7d+")
	# Painted stand identification and wheel stop lines.
	for i in [-1,1]:
		var g=group(self,Vector3(-7.25,0,i*3.12))
		shape(g,Vector3(0,.009,0),Vector3(.11,.015,2.2),AMBER)
		shape(g,Vector3(-.71,.012,0),Vector3(1.27,.018,1.78),AMBER)
		label(g,"07",Vector3(-.71,.026,0),.76,BLACK).rotation=Vector3(-PI/2,PI/2,0)
	for i in range(-8,9):
		var mark=i*2.3
		shape(self,Vector3(mark,.011,20.1),Vector3(1.4,.02,.083),WHITE)
