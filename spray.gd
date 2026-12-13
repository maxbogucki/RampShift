extends RefCounted
# A single instanced sheet of droplets per axle pair. The emitters live
# under each dolly so their wheel contact points follow the articulated train.
var emitters=[]
func build(world):
	for parent in [world.tug]+world.train:
		var node=MultiMeshInstance3D.new()
		var cloud=MultiMesh.new()
		cloud.transform_format=MultiMesh.TRANSFORM_3D
		cloud.mesh=QuadMesh.new()
		cloud.instance_count=192
		for i in cloud.instance_count: cloud.set_instance_transform(i,Transform3D.IDENTITY)
		cloud.custom_aabb=AABB(Vector3(-3.8,-.3,-1.95),Vector3(7.6,1.2,3.9))
		node.multimesh=cloud
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://spray.gdshader")
		if parent==world.tug:
			mat.set_shader_parameter("track",.77)
			mat.set_shader_parameter("axle",.97)
		mat.set_shader_parameter("seed",195.*emitters.size())
		node.material_override=mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible=false
		node.layers=1
		parent.add_child(node)
		emitters.append(node)

func update(s,economy):
	var active=not economy and s.wet() and absf(s.speed)>.86
	for node in emitters:
		node.visible=active
		if active:
			node.material_override.set_shader_parameter("speed",s.speed)
			node.material_override.set_shader_parameter("intensity",1. if s.weather=="Storm" else .64)
