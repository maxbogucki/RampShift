extends RefCounted
# Bay choices are in loading order C, B, A. The last one is nearest the door.
const OPTIONS=[
	["Air mail","EX 151",1250],["Parts","EX 267",2360],["Fresh fruit","EX 328",1830],
	["Machine tools","EX 440",2970],["Textiles","EX 583",1640],["Express","EX 654",2250],
	["Instruments","EX 752",2010],["Overweight","EX 889",3160]
]
const WEATHER=["Night","Day","Mist","Rain","Dawn","Storm"]
const START=["Full turnaround","Warehouse exchange","Loaded departure","Gate arrival","Drive the loader"]
const TIMES=[600,420,300]
const SPRINT=[255,210,210,285,285]
var aircraft=1
var weather=4
var stage=0
var deadline=1
var choice=[1,5,2]
var selected=0

func time_limit() -> int:
	return SPRINT[stage] if deadline==TIMES.size() else TIMES[deadline]

func time_label():
	return "%02d:%02d"%[time_limit()/60,time_limit()%60]+("    /    Sprint" if deadline==TIMES.size() else "")

func draft():
	var copy=get_script().new()
	copy.aircraft=aircraft
	copy.weather=weather
	copy.stage=stage
	copy.deadline=deadline
	copy.choice=choice.duplicate()
	copy.selected=selected
	return copy

func load_vector():
	var mass=0
	var moment=0.
	for i in 3:
		var kg=OPTIONS[choice[i]][2]
		mass+=kg
		moment+=kg*(1-i)*2.6
	return Vector2(mass,moment/maxf(mass,1))

func problem():
	for n in choice:
		if choice.count(n)>1: return "A unit can only occupy one bay"
		if OPTIONS[n][2]>3000: return "Individual bay limit is 3,000 kg"
	var total=load_vector()
	if total.x>7200: return "Maximum payload is 7,200 kg"
	if absf(total.y)>.40: return "Balance the forward and aft bays"
	return ""

func change(index,delta=1):
	match index:
		0: aircraft=1-aircraft
		1: weather=posmod(weather+delta,WEATHER.size())
		2: stage=posmod(stage+delta,START.size())
		3: deadline=posmod(deadline+delta,TIMES.size()+1)
		_: choice[index-4]=posmod(choice[index-4]+delta,OPTIONS.size())

func create_shift():
	if problem()!="": return null
	var s=preload("res://shift.gd").new([0,2,1,0,0][stage])
	s.custom=true
	if stage==3:
		s.arrival=true
		s.chocks=0.
		s.cones=0.
		s.door=0.
		s.loader=Vector2(0.,1.)
		s.straighten(-6.)
		s.bridge=3.55
		s.lift=s.LOW
	s.atlas=aircraft==1
	s.weather=WEATHER[weather]
	if stage==4:
		s.incoming=preload("res://incoming.gd").new()
		s.incoming.stage(s)
	s.LIMIT=float(time_limit())
	s.speed_limit=0.
	for i in 3:
		var item=OPTIONS[choice[i]]
		s.KG[i+3]=item[2]
		s.IDS[i+3]=item[1]
		s.packs[i+3]=[0,1,2,1,0,0,1,0][choice[i]]
		if choice[i]==6: s.speed_limit=9.
	return s
