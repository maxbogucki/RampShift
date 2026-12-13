extends Node
# Compact rear views run only from the driving seat. Stagger updates
# between the two mirrors to avoid drawing both alongside a wet apron pass.
var displays=[]
var eyes=[]
var faces=[]
var state=[]
var elapsed=0.
var side=0
var active=false
var redraws=0
var interval=.04
var full_interval=.04

func setup(world):
	var portable=OS.has_feature("web") or DisplayServer.is_touchscreen_available()
	if portable: interval=.056
	full_interval=interval
	for sign_z in [-1,1]:
		var viewport=SubViewport.new()
		viewport.size=Vector2i(80,144) if portable else Vector2i(112,204)
		viewport.positional_shadow_atlas_size=0
		viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		add_child(viewport)
		var eye=Camera3D.new()
		eye.cull_mask=1
		eye.fov=74
		eye.near=.18
		eye.far=32.
		viewport.add_child(eye)
		eye.current=true
		eyes.append(eye)
		displays.append(viewport)
		var display=MeshInstance3D.new()
		var plane=QuadMesh.new()
		plane.size=Vector2(.17,.31)
		display.mesh=plane
		var silver=StandardMaterial3D.new()
		silver.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		silver.albedo_texture=viewport.get_texture()
		silver.uv1_scale=Vector3(-1,1,1)
		silver.uv1_offset=Vector3(1,0,0)
		display.material_override=silver
		display.layers=2
		display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.tug.add_child(display)
		display.position=Vector3(.988,1.69,.97*sign_z)
		display.rotation.y=-PI/2
		display.visible=false
		faces.append(display)

func refresh(i,world):
	var pos=world.tug.global_transform
	var flank=-1 if i==0 else 1
	var origin=pos*Vector3(.96,1.69,flank*1.07)
	var aim=pos*Vector3(-5.1,.46,flank*1.87)
	eyes[i].look_at_from_position(origin,aim)
	displays[i].render_target_update_mode=SubViewport.UPDATE_ONCE
	redraws+=1

func sync(enabled,world,s,dt):
	if not enabled:
		if active:
			for face in faces: face.visible=false
		active=false
		return
	var current=[s.tug,s.heading,s.moving,s.progress,s.lift,s.loader,world.day,s.weather,s.job,s.collected]
	elapsed+=dt
	if not active:
		active=true
		for i in 2:
			refresh(i,world)
			faces[i].visible=true
	elif elapsed>=interval and (state!=current or elapsed>.38):
		refresh(side,world)
		side=1-side
	else: return
	state=current
	elapsed=0.
