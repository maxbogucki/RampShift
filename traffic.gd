extends Node3D
# Service vehicles run on the far perimeter road, beyond the playable apron.
var vans=[]
var distance_m=0.
func build(scene):
	scene.add_child(self)
	# Broken lane dividers stop at the far ramp, outside the tug bounds.
	var road=scene.group(self)
	for j in range(-15,16):
		for z in [-37.625,-40.875]:
			scene.shape(road,Vector3(j*6.,.012,z),Vector3(2.9,.015,.105),scene.WHITE)
	for z in [-34.46,-44.1]:
		scene.shape(road,Vector3(0,.012,z),Vector3(184,.015,.11),scene.AMBER)
	for i in 3:
		var van=scene.group(self)
		vans.append(van)
		var body=scene.WHITE if i!=1 else scene.AMBER
		scene.shape(van,Vector3(0,.55,0),Vector3(6.35,.57,2.32),scene.DARK)
		scene.shape(van,Vector3(-1.1,1.92,0),Vector3(4.34,2.27,2.26),body)
		scene.shape(van,Vector3(2.,1.14,0),Vector3(1.94,.81,2.23),body)
		scene.shape(van,Vector3(1.95,1.98,0),Vector3(1.71,.95,2.13),scene.INK)
		scene.shape(van,Vector3(1.91,2.49,0),Vector3(1.79,.12,2.25),body)
		scene.shape(van,Vector3(1.87,2.61,0),Vector3(.24,.17,.24),"ff8812+")
		scene.halo(van,Vector3(1.87,2.73,0),2.9,"ff872e",1.3)
		for k in [-1,1]:
			for x in [-2.14,2.03]:
				scene.shape(van,Vector3(x,.447,1.03*k),Vector3(.9,.416,.9),scene.BLACK,"round").rotation.x=PI/2
				scene.shape(van,Vector3(x,.447,1.206*k),Vector3(.46,.096,.46),scene.SILVER,"round").rotation.x=PI/2
			scene.shape(van,Vector3(1.24,1.97,1.08*k),Vector3(.114,1,.08),body)
			scene.shape(van,Vector3(-1.1,1.63,1.139*k),Vector3(4.36,.39,.04),scene.TEAL if i!=1 else scene.ORANGE)
			scene.shape(van,Vector3(3.01,1,.77*k),Vector3(.1,.27,.39),"ffe7bd+")
			scene.shape(van,Vector3(-3.31,.96,.88*k),Vector3(.1,.21,.21),"ff3723+")
			scene.halo(van,Vector3(3.14,1,.77*k),2.45,"fff2bf",1.4)
		details(scene,van,body,i)
		merge_trim(van)
		scene.batch_rigid(van)
		van.rotation.y=PI if i==1 else 0.
	advance(0.)

func advance(dt):
	distance_m=fmod(distance_m+dt*5.5,240.)
	for i in vans.size():
		var sign_x=-1 if i==1 else 1
		vans[i].position=Vector3(sign_x*(fposmod(distance_m+77.*i+19.,240.)-120.),0.,-36.-i*3.25)

func details(w,van,body,index):
	var trim=w.STEEL
	var edge=w.SILVER
	var dark=w.BLACK
	w.shape(van,Vector3(2.922,.51,0),Vector3(.75,.29,2.35),trim)
	w.shape(van,Vector3(3.012,1.08,0),Vector3(.096,.55,1.08),dark)
	for i in 4:
		w.shape(van,Vector3(3.07,.89+i*.119,0),Vector3(.045,.037,1.03),trim)
	w.shape(van,Vector3(2.868,1.96,0),Vector3(.102,1.02,.072),body).rotation.z=.136
	w.shape(van,Vector3(2.88,1.605,0),Vector3(.047,.062,1.97),dark)
	w.shape(van,Vector3(1.92,2.55,0),Vector3(1.94,.083,2.37),edge)
	for side in [-1,1]:
		var z=side*1.151
		for x in [-3.222,1.006]:
			w.shape(van,Vector3(x,1.925,z),Vector3(.087,2.29,.055),edge)
		for y in [.86,3.022]:
			w.shape(van,Vector3(-1.1,y,z),Vector3(4.33,.085,.055),edge)
		for j in 9:
			w.shape(van,Vector3(-2.94+j*.447,1.036,z),Vector3(.25,.057,.042),w.WHITE if j%2 else w.ORANGE)
		for x in [-2.14,2.03]:
			w.shape(van,Vector3(x,.447,side*1.268),Vector3(.22,.046,.22),trim,"round").rotation.x=PI/2
			w.shape(van,Vector3(x-.49,.47,z),Vector3(.066,.69,.19),dark)
		w.shape(van,Vector3(2.79,1.97,side*1.09),Vector3(.105,1.02,.085),body).rotation.z=.148
		w.shape(van,Vector3(2.01,1.98,side*1.084),Vector3(.057,.97,.063),trim)
		w.shape(van,Vector3(1.47,1.395,z),Vector3(.229,.068,.057),dark)
		w.shape(van,Vector3(1.27,1.15,side*1.127),Vector3(.038,.71,.042),trim)
		w.shape(van,Vector3(2.55,2.26,side*1.246),Vector3(.058,.068,.416),dark)
		w.shape(van,Vector3(2.55,2.037,side*1.419),Vector3(.149,.424,.179),dark)
		w.shape(van,Vector3(2.447,2.032,side*1.419),Vector3(.063,.351,.166),edge)
		w.shape(van,Vector3(3.023,1.346,.964*side),Vector3(.14,.081,.208),w.ORANGE)
		for j in 3:
			var mark=w.shape(van,Vector3(.026+j*.16,2.363,z),Vector3(.085,.47,.044),w.INK if index==1 else w.STEEL)
			mark.rotation.z=-.36

# One colored instance buffer per van keeps small trim out of separate
# draw calls. Lamps and wheels retain their own materials.
func merge_trim(van):
	var boxes=[]
	for part in van.get_children():
		if part is MeshInstance3D and part.mesh is BoxMesh and part.scale.length()<2. and not part.mesh.material.emission_enabled and part.mesh.material.metallic==0.:
			boxes.append(part)
	var group=MultiMeshInstance3D.new()
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	var box=BoxMesh.new()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.51
	box.material=mat
	batch.mesh=box
	batch.instance_count=boxes.size()
	for i in boxes.size():
		var part=boxes[i]
		batch.set_instance_transform(i,part.transform)
		batch.set_instance_color(i,part.mesh.material.albedo_color)
		part.free()
	group.multimesh=batch
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	van.add_child(group)
