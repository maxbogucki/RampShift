extends Node
var channels={}
var previous=""
var collisions=0
var win=false
var rolling=false
var sweep=0.
var returning=false
var source
const LOCAL=["motor","tires","reverse","lift","rollers","departure","settle","pressure","latch"]
var last_locks=[]
var axles=[]
const ONESHOTS=["latch","click","clear","pressure","settle","wiper"]

func _ready():
	for name in ["rain","apron","departure","motor","reverse","lift","rollers","tires"]+ONESHOTS:
		var player=AudioStreamPlayer3D.new() if name in LOCAL else AudioStreamPlayer.new()
		if name in LOCAL:
			player.unit_size=7.5
			player.max_db=-14.
			# The jet already has its own flyby envelope. Retain stereo panning only.
			player.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED if name=="departure" else AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			player.panning_strength=.68
		var stream=load("res://audio/"+name+".wav")
		if name not in ONESHOTS:
			stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
			stream.loop_end=stream.get_length()*stream.mix_rate
		player.stream=stream
		player.volume_db=-14
		add_child(player)
		channels[name]=player

	for i in 5:
		var wheel=AudioStreamPlayer3D.new()
		wheel.stream=preload("res://audio/joint.wav")
		wheel.unit_size=5.
		wheel.max_db=-24.
		wheel.max_polyphony=2
		add_child(wheel)
		axles.append(wheel)

func road_noise(strikes):
	for hit in strikes:
		var wheel=axles[hit[0]]
		wheel.position=hit[1]
		wheel.volume_db=-24.+hit[2]*8.
		wheel.max_db=wheel.volume_db
		wheel.pitch_scale=(.83 if hit[0]==0 else 1.+.033*hit[0])+.04*hit[3]
		wheel.play()

func locate(s,jet):
	var tug=s.xyz(s.tug,.64)
	for key in ["motor","reverse","pressure","tires"]: channels[key].position=tug
	if jet: channels.departure.position=jet.position
	channels.lift.position=Vector3(s.loader.x,1.3,(6.555 if s.loader_driving else s.DECK.y)+s.loader.y)
	if s.busy=="door": channels.lift.position=Vector3(0.,6.85,1.32)
	elif s.busy=="bridge": channels.lift.position=s.point(0,"bridge")
	if s.moving>=0:
		var p=s.pose(s.moving)
		channels.rollers.position=Vector3(p.x,p.y,p.z)
	if s.contact: channels.settle.position=tug
	elif s.busy=="rollers": channels.settle.position=channels.rollers.position
	for i in 6:
		if s.locks[i]!=last_locks[i]:
			var latch=channels.latch
			latch.position=s.point(i,s.places[i])
			latch.pitch_scale=.88 if s.locks[i] else 1.14
			latch.play()
			last_locks[i]=s.locks[i]

func loop(name,enabled,volume,pitch=1.0):
	var player=channels[name]
	player.pitch_scale=pitch
	player.volume_db=volume
	# Within the reference radius keep the authored gain curve, even in the cab.
	if player is AudioStreamPlayer3D: player.max_db=volume
	if enabled and not player.playing: player.play()
	elif not enabled and player.playing: player.stop()

func update(s,quiet,cab=false,blade=0.,jet=null):
	if source!=s or quiet:
		for p in channels.values(): p.stop()
		for wheel in axles: wheel.stop()
		last_locks=s.locks.duplicate()
		source=s
		previous=s.busy
		collisions=s.collisions
		win=s.finished
		rolling=false
		sweep=blade
		returning=false
	if quiet: return
	locate(s,jet)
	var speed=absf(s.speed)
	var load_factor=s.train_mass()/7200.
	var inside=4 if cab else 0
	loop("rain",s.wet() and s.started,(-12 if s.weather=="Storm" else -16)-inside)
	loop("apron",s.started,-21-inside)
	var audible=jet!=null and jet.visible and s.started
	if audible:
		var displacement=jet.position-Vector3(s.tug.x,1.65,s.tug.y)
		var approach=displacement.normalized().dot(Vector3(jet.SPEED,-4.6,0))
		var falloff=clampf(180./displacement.length(),0.,1.)*(1.-smoothstep(380.,630.,absf(jet.position.x)))
		loop("departure",falloff>.005,-11-inside*1.6+linear_to_db(maxf(.001,falloff)),343./(343.-approach))
	else: channels.departure.stop()
	loop("motor",speed>.05,-18+speed+load_factor*2.+inside,.66+speed*.23-load_factor*.04)
	loop("tires",speed>.2,(-25 if s.wet() else -32)+speed*1.8,.73+speed*.095)
	loop("reverse",s.speed<-.08,-24-inside)
	loop("lift",s.jogging or (not s.paused_actuator and s.busy in ["lift","bridge","door","dock"]),-16-inside,1.1 if s.target>2 else .85)
	var transport=smoothstep(0.,.16,minf(s.progress,1.-s.progress))
	loop("rollers",not s.paused_actuator and s.busy=="rollers",-19-inside+6*transport,(.86 if s.destination in ["air","bridge"] else 1.)*(.76+.24*transport))
	if speed>.65: rolling=true
	if rolling and s.parked():
		channels.pressure.play()
		rolling=false
	if s.wet() and cab and s.started and blade>sweep and not returning: channels.wiper.play()
	if not is_equal_approx(sweep,blade): returning=blade>sweep
	sweep=blade
	if collisions!=s.collisions or (previous=="rollers" and s.busy==""):
		channels.settle.play()
	elif previous!="" and s.busy=="": channels.click.play()
	if s.finished and not win: channels.clear.play()
	previous=s.busy
	collisions=s.collisions
	win=s.finished
