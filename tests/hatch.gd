extends SceneTree
func _initialize(): call_deferred("run")
func run():
	# The dummy renderer returns identity for MultiMesh instance transforms.
	var rendered=DisplayServer.get_name()!="headless"
	var game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	if rendered:
		for i in 5: await process_frame
		await RenderingServer.frame_post_draw
	var w=game.world
	var rig=w.door_rig
	var shortest=INF
	var longest=0.
	var error=0.
	var margin=INF
	for step in 121:
		game.s.door=step/120.
		w.sync(game.s,0.)
		for pair in rig.supports:
			var a=pair[0]
			var b=pair[1]
			var length=a.position.distance_to(b.position)
			shortest=minf(shortest,length)
			longest=maxf(longest,length)
			error=maxf(error,(a.position+a.basis.y*length).distance_to(b.position))
			error=maxf(error,(b.position-b.basis.y*length).distance_to(a.position))
			error=maxf(error,b.position.distance_to(w.hatch.transform*(rig.mount+pair[2])))
			margin=minf(margin,minf(absf(a.position.x),absf(b.position.x))-.046-1.59)
	var ok=(not rendered or sweep(game)) and rig.supports.size()==2 and error<.0001 and margin>.01 and shortest>maxf(rig.CYLINDER,rig.ROD)+.08 and longest<rig.CYLINDER+rig.ROD-.1
	print("Door stay range ",shortest," to ",longest,", joint mismatch ",error,", lateral clearance ",margin)
	print(("PASS " if ok else "FAIL ")+("Hatch sweep" if rendered else "Door stays"))
	game.queue_free()
	for frame in 5: await process_frame
	quit(0 if ok else 1)

# Read actual mesh bounds, including every baked MultiMesh instance. Keep
# each stay component separate, and bound the curved leaf per triangle.
func boxes(parent,transform,out):
	for child in parent.get_children():
		if not child is Node3D: continue
		var t=transform*child.transform
		if child is MultiMeshInstance3D:
			var m=child.multimesh
			for j in m.instance_count:
				out.append((t*m.get_instance_transform(j))*m.mesh.get_aabb())
		elif child is MeshInstance3D and child.mesh is ArrayMesh:
			var face=child.mesh.get_faces()
			for j in range(0,face.size(),3):
				var tri=AABB(t*face[j],Vector3.ZERO)
				out.append(tri.expand(t*face[j+1]).expand(t*face[j+2]))
		elif child is MeshInstance3D:
			out.append(t*child.mesh.get_aabb())
		else: boxes(child,t,out)

func sweep(game):
	var w=game.world
	var s=game.s
	s.lift=s.HIGH
	s.bridge=s.HIGH
	var obstacles=[]
	boxes(w.hatch,w.hatch.transform,obstacles)
	for pair in w.door_rig.supports:
		for j in [0,1,3]: boxes(pair[j],pair[j].transform,obstacles)
	var closest=INF
	var closest_top=INF
	var tests=0
	for i in 6:
		var parts=[]
		boxes(w.units[i],Transform3D.IDENTITY,parts)
		if parts.is_empty(): return false
		var bounds=parts.front()
		for part in parts: bounds=bounds.merge(part)
		s.moving=i
		s.places[i]="air" if i<3 else "bridge"
		s.destination="bridge" if i<3 else "air"
		if absf(bounds.size.x-3.18)>.002 or absf(bounds.size.z-2.44)>.002 or absf(bounds.position.y)>.002:
			print("FAIL invalid rendered cargo dimensions ",bounds)
			return false
		for frame in 181:
			s.progress=frame/180.
			var p=s.pose(i)
			var cargo=Transform3D(Basis(Vector3.UP,-p.w),Vector3(p.x,p.y,p.z))*bounds
			# World bounds are conservative through the turn. A safe gap
			# along any one axis is enough to rule out an intersection.
			for box in obstacles:
				var gap=(box.position-cargo.end).max(cargo.position-box.end)
				var separation=maxf(gap.x,maxf(gap.y,gap.z))
				closest=minf(closest,separation)
				if gap.x<0. and gap.z<0.: closest_top=minf(closest_top,gap.y)
				if separation<.001:
					print("FAIL unit ",i," frame ",frame," bounds ",cargo," part ",box)
					return false
			tests+=1
	print("Pallet poses ",tests,", door parts ",obstacles.size(),", minimum separation ",closest,", overhead ",closest_top)
	return tests==1086 and obstacles.size()>100 and closest<.1 and closest_top<1.5
