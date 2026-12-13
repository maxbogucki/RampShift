extends RefCounted
# The roster is authored, while results belong only to this local player.
const FLIGHTS=[
	{"id":"AX 763","name":"First turnaround","route":"Memphis","sky":"Night","phase":0,"limit":600,"mass":[2210,1850,2630,2400,2200,1800],"brief":"Unload three pallets, visit the shed and reload."},
	{"id":"AX 218","name":"Sunrise express","route":"Denver","sky":"Day","phase":2,"limit":165,"mass":[1820,1520,1980,1640,1220,1850],"brief":"The train is loaded. Deliver three express pallets."},
	{"id":"AX 405","name":"Cold chain","route":"Chicago","sky":"Mist","phase":1,"limit":255,"mass":[2340,1710,1550,2100,2560,2060],"brief":"Exchange chilled freight. Stay below 11 km/h loaded."},
	{"id":"AX 812","name":"Heavy weather","route":"Seattle","sky":"Rain","phase":0,"limit":420,"mass":[2510,2250,2370,2580,2330,2290],"brief":"Rain reduces braking. Move a full 7,200 kg load."},
	{"id":"AX 576","name":"Glass instruments","route":"Boston","sky":"Dawn","phase":2,"limit":180,"mass":[1620,1850,2130,1560,2020,1810],"brief":"Fragile freight. Stay below 9 km/h while loaded."},
	{"id":"AX 904","name":"Last departure","route":"Anchorage","sky":"Storm","phase":0,"limit":330,"mass":[2200,2500,2100,2730,2040,2220],"brief":"Dock in the storm. Keep the loaded train below 12 km/h."}
]
const LIMITS=[0.,0.,11.,0.,9.,12.]
var records={}
var path=""
var saved=true
var preserve_file=false

func open(location:String):
	path=location
	records.clear()
	saved=true
	preserve_file=false
	if path=="" or not FileAccess.file_exists(path): return
	var data=JSON.new()
	if data.parse(FileAccess.get_file_as_string(path))!=OK or not data.data is Dictionary:
		saved=false
		preserve_file=true
		return
	for f in FLIGHTS:
		var entry=data.data.get(f.id)
		if not entry is Array or entry.size()!=3: continue
		if not entry.all(func(n): return (n is int or n is float) and n>=0 and n<10000000): continue
		if entry[0]<1 or entry[0]>3: continue
		records[f.id]=[int(entry[0]),int(entry[1]),int(entry[2])]

	# Keep unreadable or newer format data intact. The current session
	# can still progress without replacing an unknown save file.
	if records.size()!=data.data.size():
		saved=false
		preserve_file=true

func unlocked():
	for i in FLIGHTS.size():
		if not records.has(FLIGHTS[i].id): return i
	return FLIGHTS.size()-1

func stars():
	var count=0
	for result in records.values(): count+=result[0]
	return count

func grade(s):
	return 1+int(s.elapsed<=s.LIMIT)+int(s.penalties==0)

func complete(s):
	if s.custom or not s.finished or not s.valid_load() or s.flight>unlocked(): return
	var key=FLIGHTS[s.flight].id
	var previous=records.get(key,[0,0,9999999])
	records[key]=[maxi(grade(s),previous[0]),maxi(s.score(),previous[1]),mini(s.report_seconds(),previous[2])]
	if path=="" or preserve_file: return
	var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file==null:
		saved=false
		return
	file.store_string(JSON.stringify(records))
	file.flush()
	var ok=file.get_error()==OK
	file.close()
	saved=ok and DirAccess.rename_absolute(path+".tmp",path)==OK
