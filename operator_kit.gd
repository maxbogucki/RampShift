extends "res://uniform.gd"
# Local +Y runs from the elbow to the fingertips. Local +Z is the
# back of the glove, facing away from the steering wheel center.
const GRIP="182327"
const SHELL="353f49"
const LEATHER="424e58"
const PIPING="ef821f"
const PAD="212b34"

func make(parent,key):
	if not meshes.has(key):
		surface=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		if key=="jacket": jacket()
		else: glove(-1 if key.ends_with("L") else 1,key.begins_with("rim"))
		surface.index()
		var mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mat.roughness=.77
		surface.set_material(mat)
		meshes[key]=surface.commit()
		surface=null
	var part_mesh=MeshInstance3D.new()
	part_mesh.mesh=meshes[key]
	part_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part_mesh)
	return part_mesh

func jacket():
	# Scaled like the other arm links. Leave room at the wrist for the glove.
	origin=Vector3.ZERO
	profile([[-.684,0.,0.,DARK],[-.655,.33,.36,NAVY],[-.594,.52,.53,NAVY],
		[-.49,.59,.61,NAVY],[-.415,.602,.59,NAVY],[-.37,.546,.56,DARK],
		[-.31,.58,.58,NAVY],[-.258,.56,.57,NAVY],[-.23,.54,.56,DARK],
		[-.175,.57,.55,NAVY],[-.08,.51,.53,NAVY],[.021,.496,.51,NAVY],
		[.04,.515,.51,DARK],[.055,.52,.514,PIPING],[.103,.512,.508,TAPE],
		[.121,.504,.496,PIPING],[.151,.46,.458,NAVY],[.175,.45,.47,DARK],
		[.19,.465,.462,NAVY],[.209,.394,.419,DARK],[.234,.38,.413,LINER],
		[.245,.389,.408,LINER],[.258,.34,.38,DARK],[.261,0.,0.,DARK]],16)

func glove(side,rim):
	origin=Vector3.ZERO
	profile([[-.122,0.,0.,GRIP],[-.116,.025,.027,GRIP],[-.105,.043,.039,GRIP],[-.085,.045,.04,PAD],
		[-.078,.046,.041,PIPING],[-.069,.044,.039,GRIP],[-.056,.041,.033,SHELL,.006],
		[-.038,.047,.031,SHELL,.014],[-.018,.052,.029,LEATHER,.019],
		[.002,.053,.026,SHELL,.023],[.013,.049,.022,GRIP,.024],
		[.022,.043,.016,GRIP,.021],[.026,0.,0.,GRIP,.019]],16)
	# Curled knuckle bands follow the rim. On the loader the fingertips
	# rest over the front edge of the broad spring-loaded buttons.
	for i in 4:
		var r=.0119-.0007*maxi(0,i-1)
		var length=[.038,.043,.04,.031][i] if rim else [.054,.062,.058,.044][i]
		origin=Vector3(side*(i-1.5)*.024,0.,0.)
		profile([[.001,.011,.017,PAD,.026],[.014,r,.019,SHELL,.026],
			[.019,r,.018,PIPING,.024],[length*.7,r,.016,LEATHER,.018],
			[length*.78,r-.001,.014,PAD,.013],[length*.92,r,.014,SHELL,.008],
			[length,r,.012,GRIP,-.002],[length+.004,0.,0.,GRIP,-.008]],10)
		origin.y=length-.007
		profile([[-.009,0.,0.,GRIP,-.012],[-.007,r,.013,GRIP,-.019],
			[.002,r,.017,GRIP,-.018],[.011,r,.013,PAD,-.009],
			[.012,0.,0.,GRIP,-.008]],10)
	origin=Vector3(-side*.049,-.033,-.008)
	profile([[-.02,0.,0.,GRIP],[-.011,.016,.022,SHELL],
		[.014,.018,.026,LEATHER,-.004],[.031,.015,.021,GRIP,-.016],
		[.047,.012,.016,GRIP,-.023],[.052,0.,0.,GRIP,-.023]],12)
