extends RefCounted
# Behind each vehicle, record the last axle through a patch of water.
# A single draw contains a fixed ring of fading contact strips.
const CAPACITY=800
const LIFE=6.5
const SPACING=.32
var node
var strips
var material
var shift
var last=[]
var cursor=0
var clock=0.
var end=0.
var sign_dir=0
var previous_loader=0.
var on_loader=false

func build(world):
	node=MultiMeshInstance3D.new()
	strips=MultiMesh.new()
	strips.transform_format=MultiMesh.TRANSFORM_3D
	strips.use_custom_data=true
	strips.mesh=QuadMesh.new()
	strips.instance_count=CAPACITY
	strips.visible_instance_count=0
	strips.custom_aabb=AABB(Vector3(-52.,-.1,0.),Vector3(105.,.3,34.))
	node.multimesh=strips
	material=ShaderMaterial.new()
	material.shader=preload("res://tracks.gdshader")
	node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible=false
	world.add_child(node)

func clear():
	strips.visible_instance_count=0
	last.clear()
	cursor=0
	clock=0.
	end=0.
	sign_dir=0
	node.visible=false

func emit(a,b,width):
	var ab=Vector3(b.x-a.x,0.,b.y-a.y)
	var axis=ab.normalized()
	var basis=Basis(ab+axis*.012,Vector3.UP.cross(axis)*width,Vector3.UP)
	var mid=(a+b)*.5
	strips.set_instance_transform(cursor,Transform3D(basis,Vector3(mid.x,.027,mid.y)))
	strips.set_instance_custom_data(cursor,Color(clock,0.,0.,1.))
	cursor=(cursor+1)%CAPACITY
	strips.visible_instance_count=mini(CAPACITY,strips.visible_instance_count+1)
	end=clock+LIFE

func update(s,dt,economy):
	if economy or not s.wet() or shift!=s or s.elapsed<clock or dt==0. and s.elapsed!=clock:
		if node.visible or last: clear()
		shift=s
		clock=s.elapsed
		if economy or not s.wet(): return
	clock=s.elapsed
	if clock>=end and node.visible: clear()
	clock=s.elapsed
	var travel=s.loader_distance-previous_loader
	previous_loader=s.loader_distance
	if on_loader!=s.loader_driving:
		last.clear()
		on_loader=s.loader_driving
	var direction=int(signf(travel if on_loader else s.speed))
	if sign_dir!=direction:
		sign_dir=direction
		last.clear()
	var moving=absf(travel)>.0001 if on_loader else absf(s.speed)>.04
	if moving:
		for i in (1 if on_loader else 5):
			var p=s.tug if i==0 else s.carts[i-1]
			var axis=Vector2.from_angle(s.heading if i==0 else s.angles[i-1])
			var axle=p-axis*((.96 if direction>0 else .98) if i==0 else 1.14)*direction
			var half_width=.77 if i==0 else 1.07
			if on_loader:
				axis=Vector2.UP.rotated(-s.loader_yaw)
				axle=s.loader+Vector2(0.,6.555)-axis*3.085*direction
				half_width=1.55
			for k in 2:
				var tip=axle+axis.orthogonal()*half_width*(k*2-1)
				var j=2*i+k
				if last.size()<=j:
					last.append(tip)
					continue
				var distance=last[j].distance_to(tip)
				if distance<SPACING: continue
				if distance<1.45: emit(last[j],tip,.31 if i==0 else .235)
				last[j]=tip
	node.visible=clock<end
	if node.visible: material.set_shader_parameter("seconds",clock)
