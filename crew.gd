extends RefCounted
# The second operator follows the same interlocks as the player.
const SOLO=0
const DRIVER=1
const LOADER=2
const PAIR=3
const MODES=["Solo","You drive","You load","Two players"]
var mode=SOLO
var delay=0.
var signed_off=false
var previous=""
var goal=0.
var arrivals=0
var correcting=false

func choose(value,s):
	arrivals=0
	correcting=false
	mode=value
	if mode!=SOLO and not s.operator: s.toggle_operator()
	delay=.6
	signed_off=false
	previous=""
	s.assisted=false

func driving(s):
	return s.busy=="" and (s.plan(true)[1]=="drive" or (previous=="drive" and not s.parked()))

func handoff(s):
	if mode!=PAIR or not driving(s) or not s.parked(): return false
	previous="drive"
	signed_off=true
	return true

func can_drive(s):
	if mode==LOADER: return false
	if mode==PAIR: return driving(s) and signed_off
	return true

func controls(s,dt,gas,turn,brake,engaged):
	if mode==SOLO: return [gas,turn,brake,engaged]
	var step=s.plan(true)
	var drive=driving(s)
	var role="drive" if drive else "load"
	if previous!=role:
		if previous=="drive": arrivals+=1
		previous=role
		delay=.58
		if drive:
			goal=step[2]
			correcting=mode==LOADER
			s.centering=.54
		signed_off=false
	delay=maxf(0,delay-dt)
	if not can_drive(s):
		gas=0.
		turn=0.
		brake=true
	if mode==LOADER:
		if drive and delay<=0:
			var gap=goal-s.tug.x
			if not s.can_assist():
				s.warn("Driver needs a clear lane   /   R to recover")
			elif correcting:
				# Do not steer the trailer chain while moving. Stop first,
				# then use the same checked correction as guided drive.
				if s.speed==0:
					if absf(s.tug.y-s.LANE)>.0001 or absf(s.heading)>.0001 or s.angles.any(func(a):return absf(a)>.0001):
						s.center_train(dt)
						if s.centering==0: correcting=false
					else: correcting=false
			else:
				var vmax=4.
				if s.speed_limit>0 and s.train_mass()>0: vmax=s.speed_limit/3.6-.12
				var safe_speed=minf(vmax,sqrt(absf(gap)*3.3))
				brake=absf(gap)<.075
				gas=0. if brake else signf(gap)*safe_speed/4.5
	elif mode==DRIVER:
		engaged=true
		if not drive and s.parked() and s.busy=="" and not s.finished and delay<=0:
			if step[1]=="bay": s.confirm_bay(s.BAYS[s.job])
			else: s.action()
			delay=.67
	return [gas,turn,brake,engaged]
