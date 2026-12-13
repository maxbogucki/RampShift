extends RefCounted
# Faceted concrete shaft, service gallery, glazed cab and rotating roof antenna.
# All dimensions are illustrative. The static skin is a single indexed mesh.
var dish
var material
var skin
var assembly
var surface
var beacon
const N=20

func point(i,y,r):
	var angle=TAU*i/N
	return Vector3(sin(angle)*r,y,cos(angle)*r)

func ring(y,r,height,top,code,glow=0.):
	for i in N:
		var a=point(i,y,r)
		var b=point(i+1,y,r)
		var c=point(i+1,height,top)
		var d=point(i,height,top)
		var normal=(b-a).cross(d-a).normalized()
		var color=Color(code).srgb_to_linear()
		var light=glow
		if glow>.01:
			light*=.6+.4*absf(sin(i*27.13))
		for v in [a,d,c,c,b,a]:
			surface.set_normal(normal)
			surface.set_color(color)
			surface.set_uv(Vector2(light,1. if v==d or v==c else 0.))
			surface.add_vertex(v)

func build(w):
	assembly=w.group(w,Vector3(9,0,-72))
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	ring(0,2.28,14.7,1.86,"98a4ab")
	for i in 6:
		ring(8.2+1.08*i,2.06-.031*i,8.31+1.08*i,2.06-.031*i,"415062")
	ring(14.7,1.86,16.5,3.6,"667788")
	ring(16.5,3.6,16.83,3.6,"172532")
	ring(16.83,3.46,17.88,3.46,"396584",.34)
	ring(17.88,3.6,18.77,3.86,"7a8899")
	ring(18.77,3.86,19.32,5.05,"303e51")
	ring(19.32,5.05,19.62,5.05,"b6c6c7")
	ring(19.62,5.05,19.62,3.81,"21303a")
	ring(19.62,3.81,20.34,3.81,"1c3345")
	ring(20.34,3.81,22.99,4.57,"59899e",.84)
	ring(22.99,4.57,22.99,5.09,"14202c")
	ring(22.99,5.09,23.32,5.09,"bcc9d2")
	ring(23.32,5.09,23.99,.001,"293449")
	surface.index()
	material=ShaderMaterial.new()
	material.shader=preload("res://tower.gdshader")
	surface.set_material(material)
	skin=MeshInstance3D.new()
	skin.mesh=surface.commit()
	skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	assembly.add_child(skin)
	surface=null
	for i in N:
		w.bar(assembly,point(i,20.31,3.82),point(i,23.,4.6),.14,w.BLACK)
		w.bar(assembly,point(i,19.55,4.95),point(i,20.56,4.95),.073,w.DARK)
		w.bar(assembly,point(i,20.56,4.95),point(i+1,20.56,4.95),.076,w.SILVER)
		if i%4==0:
			w.bar(assembly,point(i,19.95,4.9),point(i,19.95,5.05),.125,"ff622c+")
			w.bar(assembly,point(i,23.52,3.16),point(i,24.5+i%3,3.16),.074,w.SILVER)
	w.shape(assembly,Vector3(0,24.48,0),Vector3(1.7,1.26,1.7),w.STEEL,"round")
	w.shape(assembly,Vector3(0,25.51,0),Vector3(.43,1.32,.43),w.DARK,"round")
	dish=w.group(assembly,Vector3(0,26.49,0))
	for i in range(-2,3):
		var panel=w.shape(dish,Vector3(i*.879,0,.081*i*i),Vector3(.84,1.05,.19),w.SILVER)
		panel.rotation.y=-.17*i
	w.bar(dish,Vector3(-1.94,0,.45),Vector3(0,-.19,1.18),.092,w.DARK)
	w.bar(dish,Vector3(1.94,0,.45),Vector3(0,-.19,1.18),.092,w.DARK)
	w.batch_rigid(dish)
	w.shape(assembly,Vector3(0,27.12,0),Vector3(.11,2.54,.11),w.SILVER)
	beacon=w.shape(assembly,Vector3(0,28.52,0),Vector3(.28,.32,.28),"ff3123+")
	w.halo(w,Vector3(9,28.59,-72),3.26,"ff473a",1.55)

func advance(dt):
	dish.rotation.y=fposmod(dish.rotation.y+dt*TAU/5.,TAU)
