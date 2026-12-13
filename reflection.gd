extends SubViewport
# A layer shared by the main camera and an upside-down, low-resolution view.
# The reflective surface itself must never be visible in this view.
const MIRROR_LAYER = 1 << 4
var eye:Camera3D
var material:ShaderMaterial
var last_state=[]
var elapsed=0.0
var width=512

func setup(scene):
	eye=Camera3D.new()
	material=scene.ground
	for item in scene.find_children("*","GeometryInstance3D",true,false):
		if item==scene.tracks.node or item.get_parent()==scene.scatter or item in scene.spray.emitters or item==scene.rain or item.material_override==material or item is Label3D: continue
		if item is MeshInstance3D:
			if item.mesh is PlaneMesh: continue
			if item.mesh is BoxMesh or item.mesh is CylinderMesh:
				if item.scale.length_squared()<.48 or item.global_position.y<.07: continue
		elif not item is MultiMeshInstance3D: continue
		item.layers|=MIRROR_LAYER
	if DisplayServer.is_touchscreen_available() or OS.has_feature("web"): width=384
	size=Vector2i(width,roundi(width*.5625))
	render_target_update_mode=SubViewport.UPDATE_ONCE
	positional_shadow_atlas_size=0
	eye.cull_mask=MIRROR_LAYER
	eye.far=110.
	add_child(eye)
	eye.current=true
	material.set_shader_parameter("mirror_image",get_texture())
	material.set_shader_parameter("mirror_strength",1.0)

func sync(cam:Camera3D,scene,s,dt):
	var screen=cam.get_viewport().size
	var ratio=float(screen.x)/maxf(1,screen.y)
	var dims=Vector2i(width,maxi(96,roundi(width/ratio))) if ratio>=1 else Vector2i(maxi(96,roundi(width*ratio)),width)
	var state=[cam.global_transform,cam.fov,scene.day,s.tug,s.heading,s.lift,s.bridge,s.loader,s.door,s.moving,s.progress,s.job,s.collected,dims,scene.weather]
	elapsed+=dt
	# Stay below 20 Hz in motion and refresh slowly for the parked beacon.
	# Resize, day/night and camera cuts take effect immediately.
	var cut=not last_state.is_empty() and cam.global_position.distance_squared_to(last_state[0].origin)>9.
	if not cut and dims==size and not last_state.is_empty() and scene.day==last_state[2]:
		if elapsed<.05 or (last_state==state and elapsed<.45): return
	if dims!=size: size=dims
	elapsed=0.
	last_state=state
	var mirror=Vector3(1,-1,1)
	var basis=cam.global_basis
	eye.global_transform=Transform3D(Basis(basis.x*mirror,-basis.y*mirror,basis.z*mirror),cam.global_position*mirror)
	eye.fov=cam.fov
	render_target_update_mode=SubViewport.UPDATE_ONCE
