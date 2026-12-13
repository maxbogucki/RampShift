extends SceneTree
# Inject handovers in the middle of live machinery and drive legs. Keep
# driver and platform duties separate and press the same actions a player can.
const Shift=preload("res://shift.gd")
const Crew=preload("res://crew.gd")
var rng=RandomNumberGenerator.new()
var changes=0
var motion_changes=0
var failed=0
func _initialize():
	rng.seed=76344
	for i in 6:
		for run in 2:
			var s=Shift.new(i)
			var c=Crew.new()
			c.choose(1+rng.randi_range(0,2),s)
			var next_change=rng.randf_range(3.,11.)
			var t=0.
			var valid=true
			while t<620. and not s.finished:
				var dt=rng.randf_range(.015,.043)
				t+=dt
				if t>=next_change:
					next_change+=rng.randf_range(4.,16.)
					var other=1+(c.mode+rng.randi_range(0,1))%3
					if not s.parked() or s.busy!="": motion_changes+=1
					c.choose(other,s)
					changes+=1
				var step=s.plan(true)
				var throttle=0.
				var braking=false
				if step[1]=="drive" and s.busy=="":
					if c.mode==Crew.PAIR and not c.signed_off and s.parked(): c.handoff(s)
					if c.can_drive(s):
						var gap=step[2]-s.tug.x
						braking=absf(gap)<.068
						throttle=signf(gap)*minf(.53,sqrt(absf(gap)*3.1)/4.5)
				elif s.busy=="" and s.parked() and c.mode!=Crew.DRIVER:
					if step[1]=="bay": s.confirm_bay(s.BAYS[s.job])
					else: s.action()
				var input=c.controls(s,dt,throttle,0.,braking,true)
				s.update(dt,input[0],input[1],input[2],input[3])
				if not is_finite(s.tug.x) or not is_finite(s.tug.y) or s.collisions or s.penalties:
					valid=false
					break
			if not s.finished or not s.valid_load() or not valid:
				print("FAIL flight ",i," mode ",c.mode," step ",s.plan()," previous ",c.previous," signed ",c.signed_off," speed ",s.speed," tug ",s.tug," notice ",s.message)
				failed+=1
	print("Role changes ",changes," moving ",motion_changes," failures ",failed)
	quit(0 if failed==0 and motion_changes>=100 else 1)
