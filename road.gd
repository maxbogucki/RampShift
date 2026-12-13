extends RefCounted
# Match the concrete grid in apron.gdshader. Track each axle center so
# the rear dollies reach a joint later, including in a turn or reverse.
const SLAB=5.8
const ORIGIN=Vector2(2.7,.8)
var previous=[]
var shift
var bump=0.
var pitch=0.
var roll=0.
var events=0

func update(s,dt):
	var reset=shift!=s or dt<=0.
	shift=s
	if reset:
		previous.clear()
		bump=0.
		pitch=0.
		roll=0.
		events=0
	var strikes=[]
	bump*=exp(-dt*17.)
	pitch*=exp(-dt*12.)
	roll=lerpf(roll,clampf(s.speed*s.speed*s.steering*.0017,-.023,.023),1.-exp(-dt*6.))
	for i in 5:
		var center=s.tug if i==0 else s.carts[i-1]
		var heading=s.heading if i==0 else s.angles[i-1]
		var axis=Vector2.from_angle(heading)
		for side in [-1,1]:
			var pos=center+axis*(side*(.98 if i==0 else 1.14))
			if reset:
				previous.append(pos)
				continue
			var index=i*2+(1 if side==1 else 0)
			var old=previous[index]
			previous[index]=pos
			if absf(s.speed)<.45 or old.distance_squared_to(pos)>1.: continue
			var a=((old+ORIGIN)/SLAB).floor()
			var b=((pos+ORIGIN)/SLAB).floor()
			if a==b: continue
			var normal_speed=absf(pos.x-old.x) if a.x!=b.x else absf(pos.y-old.y)
			var intensity=clampf(normal_speed/(dt*4.5),0.,1.)
			if intensity<.12: continue
			events+=1
			strikes.append([i,Vector3(pos.x,.29,pos.y),intensity,side])
			if i==0:
				bump=.009*intensity
				pitch=side*.005*intensity
	return strikes
