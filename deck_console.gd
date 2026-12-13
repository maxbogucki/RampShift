extends RefCounted
# The three upper indicators belong to the machine, independent of the HUD.
const ACTIVE="5df5cc+"
const IDLE="233240"
const HOLD="ffac34+"
var display
var lamps=[]
var scope
var panel
var keys=[]
var w

func build(world):
	w=world
	var stage=w.stages[0]
	panel=w.group(stage,Vector3(2.19,1.282,-.65))
	panel.rotation.x=-.22
	w.shape(panel,Vector3.ZERO,Vector3(.581,.335,.103),w.BLACK)
	w.shape(panel,Vector3(0,0,.043),Vector3(.564,.314,.032),w.DARK)
	w.shape(panel,Vector3(0,.009,.058),Vector3(.499,.234,.012),"06131a")
	for k in [-1,1]:
		for j in [-1,1]:
			var bolt=w.shape(panel,Vector3(k*.264,j*.132,.064),Vector3(.013,.007,.013),w.SILVER,"round")
			bolt.rotation.x=PI/2
	w.label(panel,"AX   /   30     •     HIGH LOADER",Vector3(0,-.135,.062),.019,w.WHITE)
	display=w.label(panel,"",Vector3(-.071,.031,.066),.046,"a5f9ef")
	display.shaded=false
	for j in 3:
		var x=-.185+j*.177
		w.shape(panel,Vector3(x,.14,.06),Vector3(.049,.023,.008),w.BLACK)
		lamps.append(w.shape(panel,Vector3(x,.14,.067),Vector3(.038,.012,.007),IDLE))
		w.label(panel,["DOCK","LEVEL","LOCK"][j],Vector3(x+.061,.14,.067),.018,w.WHITE)
	scope=ShaderMaterial.new()
	scope.shader=preload("res://deck_console.gdshader")
	w.shape(panel,Vector3(.156,.008,.066),Vector3(.146,.205,.005),w.BLACK).material_override=scope
	for k in [-1,1]:
		var p=Vector3(2.175+k*.163,1.049,-.392)
		w.shape(stage,p,Vector3(.115,.029,.121),w.BLACK)
		keys.append(w.shape(stage,p+Vector3.UP*.036,Vector3(.093,.056,.103),w.AMBER))
	w.batch_rigid(panel,lamps)

func sync(s):
	var level=absf(s.bridge-s.lift)<.01
	var secured=true
	for place in ["lift","bridge"]:
		var unit=s.places.find(place)
		if unit>=0 and not s.locks[unit]: secured=false
	var state=[s.loader==Vector2.ZERO and s.support()>.99,level,secured and s.busy!="rollers"]
	for i in 3:
		lamps[i].material_override=w.paint(ACTIVE if state[i] else HOLD if i==2 or i==0 else IDLE)
	display.text="BR  %4.2f m\nLF  %4.2f m"%[s.bridge,s.lift]
	scope.set_shader_parameter("levels",Vector2(s.bridge-s.LOW,s.lift-s.LOW)/(s.HIGH-s.LOW))
	scope.set_shader_parameter("secured",float(state[2]))
	for i in 2:
		keys[i].position.y=1.085-(.026*sin(PI*s.progress) if s.busy!="" else 0.)
