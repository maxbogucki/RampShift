extends SceneTree
# Run every valid ordered load. Rotate through both airframes, the first four
# entry points, both control schemes and every lighting preset.
const Plan=preload("res://dispatch.gd")
const Aim=preload("res://aim.gd")
var aimed=0
var missed=0
var errors=0
var overtime=0
func fly(p,manual):
	var s=p.create_shift()
	if manual: s.set_precision(true)
	var aim=Aim.new()
	var dt=1./60
	for j in 120:
		if s.finished: break
		var step=s.plan()
		if step[1]=="bay":
			s.confirm_bay(s.BAYS[s.job])
			continue
		if manual and step[1]=="drive":
			var stopping=false
			for f in 3600:
				var gap=step[2]-s.tug.x
				var speed_limit=s.speed_limit/3.6-.1 if s.speed_limit>0 && s.train_mass()>0 else 3.6
				var gas=signf(gap)*minf(speed_limit,sqrt(6.*absf(gap)))/4.5
				if step.size()>3:
					aim.update(s,step,dt)
					if aim.in_range: stopping=true
				elif absf(gap)<.08: stopping=true
				s.update(dt,gas,0.,stopping)
				if stopping and s.speed==0:
					if step.size()>3:
						aimed+=1
						if not s.aligned(step[3],aim.goal.x): missed+=1
					break
			continue
		if manual and step[1]=="dock":
			for f in 480:
				var side=signf(s.loader.x) if absf(s.loader.x)>.014 else 0.
				var push=(1. if s.loader.y>.052 else 0.) if s.job<6 else (-1. if s.loader.y<.85 else 0.)
				if side==0 and push==0: break
				s.update(dt,push,side)
		s.action()
		for i in 2400:
			if s.busy=="" and not s.assisted: break
			s.update(dt)
	if not s.finished or not s.valid_load() or not s.payload().is_equal_approx(p.load_vector()) or s.penalties:
		print("FAIL ",p.choice," ",p.stage," manual ",manual," ",s.plan()," ",s.penalties," ",s.tug)
		errors+=1
	if s.elapsed>s.LIMIT: overtime+=1

func _initialize():
	var p=Plan.new()
	var count=0
	for a in 8:
		for b in 8:
			for c in 8:
				p.choice=[a,b,c]
				if p.problem()!="": continue
				p.stage=count%4
				p.weather=(count/4)%6
				p.deadline=(count/7)%4
				p.aircraft=(count/8)%2
				fly(p,false)
				fly(p,true)
				count+=1
				if errors>=3: break
			if errors>=3: break
		if errors>=3: break
	# Also join the steered approach to six timed precision-docking runs.
	p.stage=4
	p.choice=[1,6,2]
	p.deadline=3
	for weather in 6:
		p.weather=weather
		p.aircraft=weather%2
		fly(p,true)
	print("Manifests ",count," shifts ",2*count+6," missed predictions ",missed," of ",aimed," overdue ",overtime," failures ",errors)
	quit(0 if count==138 and aimed==767 and not missed and not errors and not overtime else 1)
