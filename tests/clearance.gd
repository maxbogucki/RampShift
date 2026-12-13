extends SceneTree
const Shift=preload("res://shift.gd")
func _initialize():
	var s=Shift.new()
	var issues={}
	var minimum=99.0
	for n in 110:
		if s.finished: break
		s.action()
		for f in 1800:
			s.update(1./60)
			if s.moving!=-1:
				var i=s.moving
				var p=s.pose(i)
				var ext=Vector2(1.59,1.22)
				for sx in [-1,1]:
					for sz in [-1,1]:
						var c=Vector2(p.x,p.z)+(ext*Vector2(sx,sz)).rotated(p.w)
						if c.y>=2.09 and c.y<=2.55 and p.y>=s.HIGH-.01:
							minimum=minf(minimum,1.70-absf(c.x))
							if absf(c.x)>1.70: issues["door"+str(i)]=c
				if s.places[i]=="air" or s.destination=="air":
					for j in 6:
						if j==i or s.places[j]!="air": continue
						var q=s.pose(j)
						var footprint=absf(cos(p.w))*1.59+absf(sin(p.w))*1.22
						if absf(q.x-p.x)<1.22+footprint and p.z<2.81:
							issues["position"+str(i)]=p
			if s.busy=="" and not s.assisted: break
	print("Motion envelope checks ",issues," minimum jamb margin ",minimum," m")
	quit(0 if issues.is_empty() and s.finished else 1)
