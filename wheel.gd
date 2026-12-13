extends RefCounted
# One shared mesh for the tug, loader and all sixteen dolly wheels.
# The profile is given in wheel radii, spun about the local axle (Z).
static func build(distant:=false):
	var buffer=SurfaceTool.new()
	buffer.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile=[
		[0.,.58,"556272"],[.18,.58,"8194a0"],[.21,.56,"34404c"],
		[.225,.516,"63707a"],[.31,.516,"b8bfc0"],[.4,.445,"77828a"],
		[.477,.434,"485461"],[.51,.51,"b8c4ca"],[.56,.51,"d9dbd6"],
		[.58,.468,"21262b"],[.735,.495,"1b2027"],[.84,.48,"252b31"],
		[.91,.443,"181e24"],[.977,.397,"23272d"],[1.,.32,"1c2126"],
		[1.,.24,"24272b"],[.968,.224,"080c11"],[.968,.2,"080c11"],
		[1.,.186,"1e242a"],[1.,.032,"23282d"],[.972,.019,"11151a"],[.972,0.,"11151a"]]
	var steps=16 if distant else 40
	if distant:
		profile=[profile[0],profile[1],profile[3],profile[5],profile[8],
			profile[10],profile[12],profile[14],profile[-1]]
	for side in [-1,1]:
		for j in steps:
			var angle=j*TAU/steps
			var u=Vector3(cos(angle),sin(angle),0)
			var v=Vector3(cos(angle+TAU/steps),sin(angle+TAU/steps),0)
			for k in range(1,profile.size()):
				var a=profile[k-1]
				var b=profile[k]
				var points=[u*a[0]+Vector3.BACK*side*a[1],v*a[0]+Vector3.BACK*side*a[1],
					v*b[0]+Vector3.BACK*side*b[1],u*b[0]+Vector3.BACK*side*b[1]]
				var color=Color(b[2])
				if not distant and k==5 and j%5<2: color=Color("111923")
				if k==11 and j==2: color=Color("d8aa59")
				if k>=15 and j%2: color=color.darkened(.18)
				buffer.set_color(color)
				for idx in ([0,1,2,0,2,3] if side>0 else [0,2,1,0,3,2]):
					buffer.add_vertex(points[idx])
		if distant: continue
		for j in 8:
			var angle=j*TAU/8
			var center=Vector3(cos(angle)*.27,sin(angle)*.27,.517*side)
			for i in 6:
				var a=Vector3(cos(i*TAU/6),sin(i*TAU/6),0)*.043
				var b=Vector3(cos((i+1)*TAU/6),sin((i+1)*TAU/6),0)*.043
				var h=Vector3.BACK*.046*side
				buffer.set_color(Color("535967"))
				for p in [a,b,a+h,b,b+h,a+h]:
					buffer.add_vertex(center+p*Vector3(1,side,1))
				buffer.set_color(Color("a9b1ac"))
				for p in [a,Vector3.ZERO,b]:
					buffer.add_vertex(center+h+p*Vector3(1,side,1))
	buffer.generate_normals()
	buffer.index()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.65
	buffer.set_material(mat)
	return buffer.commit()
