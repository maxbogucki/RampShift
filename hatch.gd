extends RefCounted
# Port main-deck hatch, dimensions in metres. The side stays pivot just
# outside the pallet path. Each half retains its length as the rod slides.
const HALF_WIDTH=1.656
const FOOT=Vector3(0,4.85,2.31)
const CYLINDER=1.30
const ROD=1.25
var supports=[]
var mount
var hatch
var skin=ShaderMaterial.new()

func point(a,inset=0.):
	return Vector3(0,4.56+sin(a)*(2.705-inset),cos(a)*(2.515-inset))-hatch.position

# Keep vertices in airframe coordinates so the skin shader continues the
# fuselage seam pattern when shut. The transform rotates around the hinge.
func build_leaf():
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 49:
		var a=1.0165-row*.092112/4.
		var normal=Vector3(0,sin(a)/2.705,cos(a)/2.515).normalized()
		for x in [-1.69,1.69]:
			mesh.set_normal(normal)
			mesh.add_vertex(point(a,-.006)+hatch.position+Vector3.RIGHT*x)
		if row>0:
			var start=(row-1)*2
			for j in [0,1,2,2,1,3]: mesh.add_index(start+j)
	skin.shader=preload("res://skin.gdshader")
	var leaf=MeshInstance3D.new()
	leaf.mesh=mesh.commit()
	leaf.material_override=skin
	leaf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	leaf.position=-hatch.position
	hatch.add_child(leaf)

func build(w):
	hatch=w.hatch
	mount=point(.69,.128)
	build_leaf()
	# Inner rib flanges, perimeter gasket and two runs of hat section.
	for i in 12:
		var a=1.0165-(i+.5)*.092112
		var length=.092112*Vector2(2.705*cos(a),2.515*sin(a)).length()
		for side in [-1,1]:
			w.shape(hatch,point(a,.021)+Vector3.RIGHT*side*1.685,Vector3(.016,length+.006,.108),w.DARK).rotation.x=-a
		for j in 6:
			var offset=Vector3.RIGHT*(-1.47+j*.588)
			w.shape(hatch,point(a,.077)+offset,Vector3(.039,length,.09),w.SILVER).rotation.x=-a
			w.shape(hatch,point(a,.123)+offset,Vector3(.072,length,.014),w.STEEL).rotation.x=-a
		if i in [3,8]:
			w.shape(hatch,point(a,.067),Vector3(3.34,.055,.055),w.STEEL).rotation.x=-a
			w.shape(hatch,point(a,.096),Vector3(3.34,.087,.012),w.SILVER).rotation.x=-a
	# Lower closure rail, recessed catches, identification stripes.
	var edge=point(-.068,.079)
	w.shape(hatch,edge,Vector3(3.36,.094,.096),w.STEEL)
	for j in 6:
		var x=-1.47+j*.588
		var p=edge+Vector3.RIGHT*x
		w.shape(hatch,p,Vector3(.172,.159,.121),w.DARK)
		w.shape(hatch,p+Vector3(0,-.017,-.063),Vector3(.115,.071,.019),w.SILVER)
		w.shape(hatch,p+Vector3(0,.055,-.066),Vector3(.118,.018,.013),w.AMBER)
		w.shape(hatch,Vector3(x,0,0),Vector3(.125,.254,.125),w.STEEL,"round").rotation.z=PI/2
	# Fixed shoes and sliding pistons are separate from the moving leaf.
	for side in [-1,1]:
		var offset=Vector3.RIGHT*HALF_WIDTH*side
		var foot=FOOT+offset
		w.shape(hatch,mount+offset,Vector3(.075,.129,.215),w.STEEL).rotation.x=-.69
		var group=w.group(w)
		var piston=w.group(w)
		var shoe=w.group(w,foot)
		w.shape(shoe,Vector3.ZERO,Vector3(.087,.169,.215),w.STEEL)
		w.shape(group,Vector3.UP*CYLINDER*.5,Vector3(.074,CYLINDER,.074),w.DARK,"round")
		for y in [.091,CYLINDER-.073]:
			w.shape(group,Vector3.UP*y,Vector3(.084,.056,.084),w.SILVER,"round")
		w.shape(piston,Vector3.DOWN*ROD*.5,Vector3(.041,ROD,.041),w.SILVER,"round")
		for joint in [group,piston]:
			w.shape(joint,Vector3.ZERO,Vector3(.114,.091,.114),w.STEEL,"round").rotation.z=PI/2
		group.position=foot
		supports.append([group,piston,offset,shoe])
	sync()

func sync():
	for pair in supports:
		var cylinder=pair[0]
		var piston=pair[1]
		piston.position=hatch.transform*(mount+pair[2])
		cylinder.quaternion=Quaternion(Vector3.UP,(piston.position-cylinder.position).normalized())
		piston.quaternion=cylinder.quaternion
