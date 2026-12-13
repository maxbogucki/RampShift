extends Node3D
var materials=[]
func build():
	for direction in [1,-1]:
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://scatter.gdshader")
		mat.set_shader_parameter("tone",Color("abcfff" if direction==1 else "ffca8c"))
		materials.append(mat)
		var bounds=BoxMesh.new()
		bounds.size=Vector3(16.,15.,26.)
		for x in [-45,-23,-1,21,43] if direction==1 else [-31,17,38]:
			var shaft=MeshInstance3D.new()
			shaft.mesh=bounds
			shaft.material_override=mat
			shaft.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shaft.layers=1<<6
			shaft.position=Vector3(x,7.5,-7.5 if direction==1 else 20.5)
			if direction<0: shaft.rotation.y=PI
			add_child(shaft)

func adjust(day,weather,economy):
	visible=not day and not economy
	var density=.42 if weather in ["Storm","Mist"] else .27 if weather=="Rain" else .15
	for mat in materials: mat.set_shader_parameter("density",density)
