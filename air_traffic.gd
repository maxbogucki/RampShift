extends Node3D
# A distant twinjet above the perimeter buildings, independent of the
# handling stand. The path wraps far beyond the view of the player.
const INTERVAL=79.
const SPEED=71.
var seconds=0.
var beacon
var flash=[]
var lights=[]
var body
var material

func build(scene):
	scene.add_child(self)
	body=MeshInstance3D.new()
	add_child(body)
	var mesh=ImmediateMesh.new()
	body.mesh=mesh
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.roughness=.55
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
	var white=Color("d6dfe5")
	var navy=Color("16304b")
	var metal=Color("8997a9")
	var orange=Color("ff7438")
	tube(mesh,0.,0.,[[-19.5,.05,0],[-18.7,.94,.1],[-16.8,1.68,.29],[-14.,2.,.43],
		[9.,2.,.43],[14.,1.31,1.06],[18.9,.23,1.85]],white)
	for k in [-1,1]:
		foil(mesh,Vector3(-6,0,k*1.6),Vector3(4,.79,k*17.8),9.,1.7,metal)
		foil(mesh,Vector3(11,1.6,k*1.1),Vector3(16.1,2.5,k*7.),4.7,1.2,white)
		facet(mesh,Vector3(4,.79,k*17.8),Vector3(5.7,.79,k*17.8),Vector3(6.,2.55,k*18.3),orange)
		tube(mesh,-1.47,5.83*k,[[-6.2,.9,0],[-5.6,1.09,0],[-3.,1.,0],[-1.76,.64,0]],white)
		var nav=Vector3(4,.95,k*17.8)
		lights.append(scene.halo(self,nav,8.,"ff2919" if k==1 else "29ff81",3.))
		flash.append(scene.halo(self,nav+Vector3(.6,0.,k*.4),11.,"e9f5ff",3.))
		lights.append(scene.halo(self,Vector3(-5.1,-.24,k*3.5),10.,"fff9df",2.5))
	facet(mesh,Vector3(8.,2.,0),Vector3(18.,1.7,0),Vector3(18.,9.6,0),navy)
	facet(mesh,Vector3(8.,2.,0),Vector3(15.5,9.6,0),Vector3(18.,9.6,0),navy)
	mesh.surface_end()
	beacon=scene.halo(self,Vector3(0.,2.5,0.),9.,"ff321e",3.)
	advance(0.,false)

func facet(mesh,a,b,c,col):
	mesh.surface_set_color(col)
	mesh.surface_set_normal((b-a).cross(c-a).normalized())
	for v in [a,b,c]: mesh.surface_add_vertex(v)

func foil(mesh,a,b,root,tip,col):
	var c=b+Vector3.RIGHT*tip
	var d=a+Vector3.RIGHT*root
	facet(mesh,a,b,c,col)
	facet(mesh,a,c,d,col)
	facet(mesh,a,b,a-Vector3.UP*.49,col.darkened(.22))

func tube(mesh,y,z,rings,col):
	var last=[]
	for r in rings:
		var ring=[]
		for i in 12:
			var a=i*TAU/12
			ring.append(Vector3(r[0],y+r[2]+r[1]*cos(a),z+r[1]*sin(a)))
		if last:
			for i in 12:
				facet(mesh,last[i-1],last[i],ring[i],col)
				facet(mesh,last[i-1],ring[i],ring[i-1],col)
		else:
			for i in range(2,12): facet(mesh,ring[0],ring[i-1],ring[i],Color("263541"))
		last=ring
	for i in range(2,12): facet(mesh,last[0],last[i],last[i-1],Color("263541"))

func advance(dt,day):
	seconds=fposmod(seconds+dt,INTERVAL)
	var t=fposmod(seconds-6.+INTERVAL*.5,INTERVAL)-INTERVAL*.5
	var x=80.-t*SPEED
	visible=absf(x)<640.
	if not visible: return
	position=Vector3(x,maxf(5.,81.+t*4.6),-158.)
	rotation.z=-.091
	var pulse=fposmod(seconds,1.28)
	beacon.visible=not day and pulse<.14
	for tip in flash: tip.visible=not day and pulse>.57 and pulse<.66
