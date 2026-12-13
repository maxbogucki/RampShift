extends RefCounted
# The left instrument repeats the assigned dolly's stop forecast. The
# right instrument measures speed and shows the loaded-train limit.
var callout
var distance
var speed
var limit
var tach=ShaderMaterial.new()
var marker
var scene
const ICE="c4dde7"
const RED="ff5941"
const DIM="7f9cac"

func build(w):
	scene=w
	var wheel=w.steer_wheel
	var grip=MeshInstance3D.new()
	var rubber=TorusMesh.new()
	rubber.inner_radius=.196
	rubber.outer_radius=.234
	rubber.rings=72
	rubber.ring_segments=12
	grip.mesh=rubber
	grip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grip.material_override=ShaderMaterial.new()
	grip.material_override.shader=preload("res://grip.gdshader")
	wheel.add_child(grip)
	for i in 3:
		var a=i*TAU/3.
		var p=Vector3(cos(a),0,sin(a))
		w.bar(wheel,Vector3.ZERO,p*.209,.032,w.INK)
		w.bar(wheel,p*.072+Vector3.UP*.017,p*.175+Vector3.UP*.017,.008,w.STEEL)
	w.shape(wheel,Vector3.UP*.029,Vector3(.133,.013,.133),w.STEEL,"round")
	w.shape(wheel,Vector3.UP*.038,Vector3(.124,.013,.124),w.INK,"round")
	for i in range(-1,2):
		w.bar(wheel,Vector3(-.016,.045,.012*i-.005),Vector3(.016,.045,.012*i+.005),.006,w.AMBER)
	for i in 6:
		var pin=Vector3(cos(i*TAU/6),0,sin(i*TAU/6))*.051
		w.shape(wheel,pin+Vector3.UP*.046,Vector3(.008,.005,.008),w.SILVER,"round")
	tach.shader=preload("res://gauge.gdshader")
	for side in [-1,1]:
		var panel=w.group(w.tug,Vector3(.973,1.308,.421*side))
		panel.rotation.y=side*.255
		panel.rotation.z=-.255
		w.shape(panel,Vector3(.075,-.044,0),Vector3(.142,.258,.38),w.BLACK)
		w.shape(panel,Vector3(-.002,0,0),Vector3(.018,.192,.372),w.STEEL)
		w.shape(panel,Vector3(-.012,0,0),Vector3(.014,.184,.364),w.BLACK)
		var screen=w.shape(panel,Vector3(-.021,0,0),Vector3(.008,.155,.321),w.INK)
		for x in [-1,1]:
			for y in [-1,1]:
				w.shape(panel,Vector3(-.021,.076*y,.171*x),Vector3(.009,.004,.009),w.SILVER,"round").rotation.z=PI/2
		if side>0:
			speed=w.label(panel,"P   00.0",Vector3(-.027,.006,0),.048,w.TEAL,-PI/2)
			limit=w.label(panel,"T14    KM/H",Vector3(-.027,-.044,0),.022,ICE,-PI/2)
			screen.material_override=tach
		else:
			callout=w.label(panel,"STAND  07",Vector3(-.027,.038,0),.026,ICE,-PI/2)
			distance=w.label(panel,"PARKED",Vector3(-.027,-.018,0),.042,w.TEAL,-PI/2)
			marker=w.shape(panel,Vector3(-.027,-.061,0),Vector3(.004,.004,.26),w.TEAL+"+")
		w.batch_rigid(panel)

func sync(s,brake,aim):
	var kph=absf(s.speed)*3.6
	var mass=int(s.train_mass())
	var capped=s.speed_limit>0 and mass>0
	var fast=capped and kph>s.speed_limit+.1
	var gear="P" if s.parked() else ("R" if s.speed<0 else "D")
	speed.text="%s   %04.1f"%[gear,kph]
	speed.modulate=Color(RED if fast else scene.TEAL)
	limit.text="MAX %02d   KM/H"%int(s.speed_limit) if capped else "T14    KM/H"
	limit.modulate=Color(scene.AMBER if capped else ICE)
	tach.set_shader_parameter("speed",kph)
	tach.set_shader_parameter("cap",s.speed_limit if capped else 0.)
	var color=scene.TEAL
	callout.text="TOW   /   %d KG"%mass
	distance.text="PARKED" if s.parked() else "BRAKE" if brake else "REVERSE" if s.speed<0 else "DRIVE"
	if aim!=null and aim.visible and not aim.key.is_empty() and aim.key[0]==s:
		var gap=aim.goal.x-aim.predicted.x
		callout.text="D%d   /   BRAKE  GAP"%(aim.cart+1)
		if aim.obstruction or s.contact:
			distance.text="STOP"
			color=RED
		elif aim.in_range:
			distance.text="BRAKE"
			color="c6ff53"
		elif absf(aim.angle)>=.05 or aim.side_warning():
			distance.text="ALIGN"
			color=scene.AMBER
		else:
			distance.text="%+.2f m"%gap
			color=scene.AMBER if absf(gap)<1. else ICE
	distance.modulate=Color(color)
	marker.material_override=scene.paint(color+"+")
