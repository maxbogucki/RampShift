extends RefCounted
# Touch ownership lives in HUD.holds so existing loss-of-focus and pause
# paths release the stick together with the buttons.
var enabled=false
var deflection=Vector2.ZERO
var center=Vector2.ZERO
var reach=1.

func move(point):
	deflection=((point-center)/reach).clamp(Vector2(-1,-1),Vector2.ONE)

func response(v):
	# Separate dead zones allow straight reversals and stationary steering.
	var amount=clampf((absf(v)-.135)/.865,0.,1.)
	return signf(v)*amount*(.5+.5*amount)

func axes(h):
	if not enabled or not h.holds.values().has("stick"): return Vector2.ZERO
	return Vector2(response(deflection.x),response(deflection.y))

func draw(h):
	var rect=Rect2(28,h.size.y-251,234,226) if h.tall else Rect2(23,h.size.y-199,181,179)
	h.buttons.stick=rect
	center=rect.get_center()
	reach=rect.size.y*.365
	var active=h.holds.values().has("stick")
	var offset=deflection if active else Vector2.ZERO
	var ink=h.MINT if active else h.WHITE
	h.box(rect,h.NAVY,23)
	h.draw_arc(center,reach*.83,0,TAU,64,Color("354958"),2,true)
	for v in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var p=center+v*reach
		var t=v.orthogonal()*7
		h.draw_line(center,p-v*14,Color("476274"),2,true)
		h.draw_polyline([p-v*4-t,p+v*3,p-v*4+t],ink,3,true)
	var tip=center+offset*reach
	if active: h.draw_line(center,tip,Color("50edc58a"),7,true)
	h.draw_circle(tip,reach*.33,Color("203646"),true,-1,true)
	h.draw_circle(tip,reach*.33,ink,false,3,true)
	h.draw_circle(tip,reach*.12,ink,true,-1,true)
