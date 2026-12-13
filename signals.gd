extends RefCounted
# The rotating lamp turns in tug-local space, so drivers on opposite sides
# see the sweep half a turn apart. Replay uses the recorded shift clock.
var lens=ShaderMaterial.new()
var beacon
var flare
var axis=Vector2.RIGHT
var stops=[]
var reverse=[]
var last_glare=0.
var idle=0.

func build(w):
	var tug=w.tug
	for side in [-1,1]:
		var front=Vector3(1.49,.758,.561*side)
		var back=Vector3(-1.493,.75,.573*side)
		w.shape(tug,front,Vector3(.043,.207,.372),w.BLACK)
		w.shape(tug,back,Vector3(.052,.167,.398),w.BLACK)
		for k in [-1,1]:
			var here=front+Vector3(.026,0,k*.084)
			w.shape(tug,here,Vector3(.156,.024,.156),w.SILVER,"round").rotation.z=PI/2
			w.shape(tug,here+Vector3.RIGHT*.014,Vector3(.129,.014,.129),w.DARK,"round").rotation.z=PI/2
			w.shape(tug,here+Vector3.RIGHT*.024,Vector3(.114,.009,.114),"ffebc1+","round").rotation.z=PI/2
			for j in [-1,0,1]:
				w.shape(tug,here+Vector3(.03,j*.024,0),Vector3(.003,.004,.091),"ffb350")
		for j in 3:
			var place=back+Vector3(-.03,0,side*(j-1)*.123)
			w.shape(tug,place,Vector3(.13,.018,.13),w.STEEL,"round").rotation.z=PI/2
			var lamp=w.shape(tug,place+Vector3.LEFT*.012,Vector3(.108,.019,.108),w.BLACK,"round")
			lamp.rotation.z=PI/2
			if j==0: reverse.append(lamp)
			elif j==1: stops.append(lamp)
			else: lamp.material_override=w.paint("d56811")
		# Grille lip, access panel catches, rubber bumpers and tow pin.
		w.shape(tug,Vector3(1.455,1.004,side*.449),Vector3(.046,.224,.657),w.BLACK)
		for j in 6:
			w.shape(tug,Vector3(1.485,.91+j*.037,side*.449),Vector3(.035,.014,.642),w.STEEL)
		for x in [-.78,.05,1.165]:
			w.shape(tug,Vector3(x,.63,.834*side),Vector3(.075,.061,.033),w.DARK)
			w.shape(tug,Vector3(x,.634,.856*side),Vector3(.038,.027,.022),w.SILVER)
		for j in 5:
			var center=Vector3(1.551,.34,side*(.15+j*.135))
			w.shape(tug,center,Vector3(.015,.097,.061),w.WHITE if j%2 else w.ORANGE).rotation.x=.58*side
	w.shape(tug,Vector3(1.489,.588,0),Vector3(.071,.152,.35),w.DARK)
	for y in [.526,.652]:
		w.shape(tug,Vector3(1.51,y,0),Vector3(.098,.026,.193),w.STEEL)
	w.shape(tug,Vector3(1.529,.59,0),Vector3(.061,.198,.061),w.AMBER,"round")
	lens.shader=preload("res://beacon.gdshader")
	beacon=w.shape(tug,Vector3(.32,2.257,0),Vector3(.188,.156,.188),w.AMBER,"round")
	beacon.material_override=lens
	w.shape(tug,Vector3(.32,2.341,0),Vector3(.167,.017,.167),"f69516","round")
	w.shape(tug,Vector3(.32,2.182,0),Vector3(.211,.02,.211),w.STEEL,"round")
	flare=w.halo(tug,Vector3(.32,2.273,0),1.78,"ff9024",1.)

func sync(w,s,brake,dt):
	var stopping=brake or s.parked()
	var backing=s.speed<-.025
	for lamp in stops: lamp.material_override=w.paint("ff2312+" if stopping else "a11409")
	for lamp in reverse: lamp.material_override=w.paint("fff1cd+" if backing else "697078")
	w.ground.set_shader_parameter("tail_status",Vector2(1. if stopping else .19,float(backing)))
	if not s.started: idle=fmod(idle+dt,1.2)
	axis=Vector2.from_angle(fmod(s.elapsed+idle,1.2)*TAU/1.2)
	lens.set_shader_parameter("axis",axis)
	lens.set_shader_parameter("intensity",.64 if w.day else 1.)

func aim(w,eye):
	var v=w.tug.to_local(eye)-beacon.position
	var alignment=axis.dot(Vector2(v.x,v.z).normalized())
	last_glare=pow(maxf(0.,alignment),12.)
	flare.visible=not w.day and v.y>-.23*v.length()
	flare.mesh.material.set_shader_parameter("amount",.17+3.4*last_glare)
	w.ground.set_shader_parameter("beacon",.14+last_glare)
