extends SceneTree
func _initialize():
	var cases=0
	var shocks=0
	var errors=0
	for job in 3:
		for pace in [0,1,2,3]:
			for cadence in [1,4,6,9]:
				var f=preload("res://freight_run.gd").new()
				var r=f.relay
				f.job=job
				r.on=true
				r.waiting=false
				var s=f.FreightShift.new()
				s.places[0]="cart"
				s.weather=f.SKY[job]
				s.KG[0]=f.MASS[job]
				var g={"s":s,"muted":true,"sound":{"channels":{"settle":{"position":Vector3.ZERO}}},"view":0,"pitch":0.,"zoom":1.,"orbit":0.}
				var gas=0.
				var side=0.
				var brake=false
				var boost=false
				var worst=0.
				for i in 450:
					if i%cadence==0:
						var d=atan2(r.lookahead(s),3.5)-s.heading
						side=signf(d) if absf(d)>.07 else 0.
						var gap=36.-preload("res://lane.gd").stopping_point(s)
						brake=absf(gap)<.58
						gas=signf(gap)
						boost=(pace==1 or (pace==2 and s.tug.x>19) or (pace==3 and (s.tug.x<11. or s.tug.x>20))) and s.tug.x<29.
					for j in 2:
						s.elapsed+=1./60.
						r.drive(g,f,1./60.,gas,side,brake,boost)
						worst=maxf(worst,r.stress)
						if r.leg!=0 or r.stopped(): break
					if r.leg!=0 or r.stopped(): break
				cases+=1
				if r.bruised: shocks+=1
				var expected=3. if job==1 else 2.
				if r.leg!=r.INDEX or f.penalty!=(expected if r.bruised else 0.) or (pace==0 and r.bruised):
					errors+=1
				print(job," ",pace," ",cadence," ",r.leg," %.2f %.2f %.2f %.2f %.2f "%[s.elapsed,r.score(s,f),worst,s.carts[0].x-32.,s.carts[0].y-18.5],r.reason)
	print("Steering trials ",cases," shocks ",shocks," errors ",errors)
	quit(0 if errors==0 and cases==48 and shocks>0 else 1)
