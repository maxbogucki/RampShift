extends RefCounted
# Persist one career milestone, never an arbitrary scene or running actuator.
const Shift=preload("res://shift.gd")
const Career=preload("res://career.gd")
const Crew=preload("res://crew.gd")
var path=""
var data=[]
var saved=true
var read_only=false
var detached=false

func open(location,unlocked):
	path=location
	data=[]
	saved=true
	read_only=false
	detached=false
	if path=="" or not FileAccess.file_exists(path): return
	var parser=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))==OK and valid(parser.data,Career.FLIGHTS.size()-1):
		# A roster reset may leave an otherwise valid flight unavailable.
		# Never unlock it from the checkpoint or overwrite the old progress.
		detached=parser.data[0]>unlocked
		if not detached: data=parser.data.map(func(n):return int(n))
	else:
		read_only=true
		saved=false

func valid(row,unlocked):
	if not row is Array or row.size()!=8: return false
	for n in row:
		if not (n is int or n is float) or not is_finite(n) or n<0 or n>1000000000 or n!=floor(n): return false
	if row[0]>unlocked or row[0]>=Career.FLIGHTS.size(): return false
	if row[1]<=Career.FLIGHTS[int(row[0])].phase*3 or row[1]>9: return false
	if row[6]>=Crew.MODES.size() or row[5]>1 or row[7]>1: return false
	if row[6]!=Crew.SOLO and (row[5]==0 or row[7]!=0): return false
	return row[7]<=row[5] and row[3]>=30*row[4]

func capture(s,mode):
	if s.custom or s.finished or not s.parked() or s.busy!="" or not s.locks.all(func(v):return v): return
	var row=[s.flight,s.job+s.collected,roundi(s.elapsed*1000),s.penalties,s.collisions,int(s.operator),mode,int(s.precision)]
	if not valid(row,s.flight): return
	data=row
	if path=="" or read_only: return
	var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:
		saved=false
		return
	file.store_string(JSON.stringify(data))
	file.flush()
	var ok=file.get_error()==OK
	file.close()
	if ok and detached:
		var backup=path+".unavailable"
		var i=1
		while FileAccess.file_exists(backup):
			backup=path+".unavailable-"+str(i)
			i+=1
		ok=DirAccess.copy_absolute(path,backup)==OK
		if ok: detached=false
	saved=ok and DirAccess.rename_absolute(path+".tmp",path)==OK

func clear_flight(s):
	if s.custom or data.is_empty() or data[0]!=s.flight: return
	data=[]
	if path=="" or read_only: return
	if FileAccess.file_exists(path): saved=DirAccess.remove_absolute(path)==OK

func restore(crew):
	if data.is_empty(): return null
	var s=Shift.new(data[0])
	var step=data[1]
	s.started=true
	s.elapsed=data[2]*.001
	s.penalties=data[3]
	s.collisions=data[4]
	s.operator=bool(data[5])
	crew.choose(data[6],s)
	s.precision=bool(data[7])
	s.loader=Vector2.ZERO
	s.bridge=s.HIGH
	s.lift=s.LOW if step<=6 else s.HIGH
	s.job=mini(step,3)+maxi(0,step-6)
	s.collected=clampi(step-3,0,3)
	for i in 3:
		s.places[i]="store" if i<s.collected else "cart" if i<s.job else "air"
		s.places[i+3]="air" if i<s.job-3 else "cart" if i<s.collected else "rack"
	s.straighten(4.*step if step<=3 else s.DEPOT+4. if step<=6 else 4.*(step-6))
	return s
