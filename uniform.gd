extends RefCounted
# Reuse one mesh per articulated part across the entire ground crew.
# Rows describe height, half width, depth radius, fabric and forward offset.
const NAVY="243448"
const DARK="101d29"
const BOOT="151b23"
const HI="afc83a"
const TAPE="c5dbc9"
const BAND="ffaa21"
const SKIN="855441"
const LINER="242d31"
var meshes={}
var surface
var origin=Vector3.ZERO

func part(parent,key):
	if not meshes.has(key):
		surface=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		match key:
			"vest": vest()
			"head": head()
			"trousers": trousers()
			"sleeve": sleeve()
			"forearm": forearm()
		surface.index()
		var mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mat.roughness=.72 if key!="head" else .48
		surface.set_material(mat)
		meshes[key]=surface.commit()
		surface=null
	var instance=MeshInstance3D.new()
	instance.mesh=meshes[key]
	parent.add_child(instance)
	return instance

func point(row,t):
	return origin+Vector3(row[1]*sin(t),row[0],row[2]*cos(t)+(row[4] if row.size()>4 else 0.))

func profile(rows,n=16,striped=false):
	for i in range(1,rows.size()):
		var a=rows[i-1]
		var b=rows[i]
		var radius=Vector2(a[1]+b[1],a[2]+b[2])
		for j in n:
			var u=TAU*j/n
			var v=TAU*(j+1)/n
			var vertices=[point(a,u),point(a,v),point(b,v),point(b,u)]
			var normal=[]
			for t in [u,v]:
				var tangent=Vector3(radius.x*cos(t),0,-radius.y*sin(t))
				normal.append(tangent.cross(point(b,t)-point(a,t)).normalized())
			var color=Color(b[3])
			if striped and b[0]>.24 and b[0]<=.564:
				if j in [2,9,14,21]: color=Color(TAPE)
				elif j in [0,23]: color=Color("526230")
			surface.set_color(color)
			for index in [0,3,2,0,2,1]:
				surface.set_normal(normal[1 if index in [1,2] else 0])
				surface.add_vertex(vertices[index])

func vest():
	origin=Vector3.ZERO
	profile([[-.107,.04,.03,NAVY],[-.079,.153,.117,DARK],[-.045,.181,.126,NAVY],
		[.025,.183,.133,NAVY],[.034,.201,.141,DARK],[.081,.205,.144,LINER],
		[.088,.218,.157,DARK],[.112,.218,.158,HI],[.123,.211,.152,HI],
		[.161,.208,.148,TAPE],[.184,.202,.141,HI],[.206,.211,.151,HI],
		[.24,.212,.151,TAPE],[.29,.211,.152,HI],[.336,.208,.15,HI],
		[.445,.22,.157,HI],[.51,.229,.15,HI],[.543,.212,.142,HI],
		[.564,.184,.121,HI],[.58,.127,.097,HI],[.584,.103,.088,DARK],
		[.602,.099,.088,NAVY],[.625,.085,.079,NAVY],[.689,.068,.068,SKIN]],24,true)
	# Radio mounted at chest height and a small clipped belt pouch.
	origin=Vector3(.101,.42,.143)
	profile([[-.067,.042,.021,DARK],[.048,.042,.021,LINER],[.053,.036,.019,DARK],[.057,0.,0.,DARK]],8)
	origin+=Vector3(.023,.053,0)
	profile([[0.,.006,.006,BOOT],[.073,.004,.004,BOOT]],6)
	origin=Vector3(-.166,.034,.098)
	profile([[-.081,.037,.027,DARK],[-.061,.057,.039,LINER],[.061,.056,.04,DARK],[.076,.05,.035,NAVY],[.08,0.,0.,DARK]],8)

func trousers():
	origin=Vector3.ZERO
	profile([[-.81,.062,.062,DARK],[-.76,.082,.094,NAVY],[-.742,.072,.082,DARK],
		[-.708,.084,.094,NAVY],[-.683,.08,.088,NAVY],[-.647,.081,.089,TAPE],
		[-.61,.079,.087,NAVY],[-.525,.085,.098,NAVY,-.008],[-.473,.081,.091,NAVY],
		[-.446,.086,.099,NAVY,.013],[-.402,.089,.1,NAVY,.014],[-.379,.082,.093,DARK,.005],
		[-.354,.088,.095,NAVY],[-.241,.099,.109,NAVY],[-.116,.102,.116,NAVY],[.028,.097,.118,NAVY]],12)
	profile([[-.916,0.,0.,BOOT,.045],[-.914,.087,.152,BOOT,.045],[-.878,.091,.156,LINER,.045],
		[-.865,.09,.153,BOOT,.045],[-.836,.088,.151,LINER,.046],[-.814,.083,.13,BOOT,.029],
		[-.798,.078,.101,LINER,.011],[-.742,.073,.088,BOOT],[-.728,.069,.08,LINER]],16)

func sleeve():
	origin=Vector3.ZERO
	profile([[-.338,.034,.036,DARK],[-.31,.066,.072,NAVY],[-.263,.073,.076,NAVY],
		[-.23,.069,.079,DARK],[-.204,.08,.084,NAVY],[-.153,.08,.084,NAVY],
		[-.116,.082,.086,TAPE],[-.045,.085,.091,NAVY],[.006,.079,.081,NAVY],
		[.044,.052,.06,NAVY],[.059,0.,0.,NAVY]],12)

func forearm():
	origin=Vector3.ZERO
	profile([[-.343,0.,0.,BOOT],[-.328,.049,.043,LINER],[-.287,.061,.056,BOOT],
		[-.24,.055,.059,LINER],[-.223,.056,.057,BAND],[-.21,.055,.058,DARK],
		[-.192,.062,.064,NAVY],[-.163,.058,.065,NAVY],[-.092,.068,.071,NAVY],
		[-.027,.065,.069,NAVY],[.025,.043,.046,NAVY]],12)

func head():
	origin=Vector3.ZERO
	profile([[-.114,.036,.051,SKIN,.04],[-.103,.057,.076,SKIN,.027],[-.074,.082,.099,SKIN,.009],
		[-.036,.095,.109,SKIN],[.024,.097,.114,SKIN],[.089,.093,.106,DARK]],20)
	# Tinted wraparound eye shield, brow gasket and hard hat shell.
	profile([[-.027,.098,.109,DARK,.013],[-.019,.106,.113,LINER,.015],
		[.013,.112,.119,"20384b",.015],[.022,.112,.119,"597589",.015],[.035,.108,.117,DARK,.014]],20)
	# A small recessed mouth sits below the bridge of the nose.
	origin.z=.108
	profile([[-.079,.017,.002,SKIN],[-.076,.025,.003,"4d302b"],[-.073,.016,.002,"754335"]],10)
	origin.z=.116
	profile([[-.055,.019,.011,SKIN],[-.045,.021,.022,SKIN],[-.023,.014,.012,SKIN]],10)
	origin=Vector3.ZERO
	profile([[.044,.115,.122,DARK],[.053,.144,.17,"c37613",.036],[.064,.145,.169,BAND,.036],
		[.069,.13,.14,BAND],[.079,.125,.134,"d58c15"],[.121,.12,.124,BAND],
		[.153,.101,.104,BAND],[.178,.068,.073,BAND],[.188,0.,0.,BAND]],24)
	for k in [-1,1]:
		origin=Vector3(.113*k,0,-.008)
		profile([[-.071,0.,0.,DARK],[-.061,.032,.044,BOOT],[-.036,.042,.054,LINER],
			[.047,.041,.052,BOOT],[.062,.029,.039,LINER],[.069,0.,0.,BOOT]],12)
		origin.x+=k*.028
		profile([[-.05,.012,.023,BAND],[-.033,.023,.039,"dd4d19"],[.031,.022,.038,"ef601b"],[.05,0.,0.,BAND]],12)
