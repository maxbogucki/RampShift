extends RefCounted
# Compare this dispatch with the record from before the roster update.
static func headline(s,book,previous):
	if s.custom: return "Custom job   /   Practice"
	if not book.saved: return "Session only   /   Local save unavailable"
	if previous.is_empty():
		if book.records.size()==book.FLIGHTS.size(): return "All six routes complete"
		return "Route unlocked   /   "+book.FLIGHTS[book.unlocked()].route
	if s.score()>previous[1]: return "Personal best   /   +%d points"%(s.score()-previous[1])
	if s.report_seconds()<previous[2]: return "Fastest run   /   %d s faster"%(previous[2]-s.report_seconds())
	if book.grade(s)>previous[0]: return "New star record"
	return "Best   /   %d points    •    %d s"%[previous[1],previous[2]]

static func handling_text(s):
	var extra=s.penalties-30*s.collisions
	var handling="1 contact" if s.collisions==1 else "%d contacts"%s.collisions
	if extra>0:
		handling+="   /   -%d speed or recovery"%extra if extra<1000 and s.collisions<100 else "   /   -%d other"%extra
	return handling

static func draw(h):
	var game=h.root
	var s=game.s
	var book=game.career
	var p=h.size*.5-Vector2(350,283)
	var pad=p+Vector2(32,0)
	var margin=int(s.LIMIT)-s.report_seconds()
	var stats=s.payload()
	var fleet="CUSTOM" if s.custom else book.FLIGHTS[s.flight].id+"    /    "+book.FLIGHTS[s.flight].route.to_upper()
	h.draw_rect(Rect2(Vector2.ZERO,h.size),Color("020b1688"))
	h.box(Rect2(p,Vector2(700,566)),h.NAVY,20)
	h.words(pad+Vector2(0,43),fleet+"    •    DISPATCHED",18,h.MINT,true)
	h.words(pad+Vector2(0,98),"%d pts"%s.score(),43,h.WHITE,true)
	h.words(pad+Vector2(212,94),headline(s,book,game.previous_record),20,h.WHITE,true)
	var labels=["Cargo secured","On time" if margin>=0 else "Overtime","No penalties" if s.penalties==0 else "Penalties"]
	var earned=[s.valid_load(),margin>=0,s.penalties==0]
	for i in 3:
		var base=pad+Vector2(216*i,127)
		var ink=h.AMBER if earned[i] else h.FAINT
		h.box(Rect2(base,Vector2(204,59)),Color("203445"))
		var points=PackedVector2Array()
		for j in 10:
			points.append(base+Vector2(27,29)+Vector2.UP.rotated(j*PI/5)*(15 if j%2==0 else 7))
		if earned[i]: h.draw_colored_polygon(points,ink)
		else:
			points.append(points[0])
			h.draw_polyline(points,ink,2,true)
		h.words(base+Vector2(52,36),labels[i],18,ink,true)
	var handling=handling_text(s)
	var values=[
		["Freight","%d moves  ×  150"% (s.job-s.start_job),"+%d"%s.freight_points()],
		["Time","%d s   /   %d s allotted"%[s.report_seconds(),int(s.LIMIT)],"%+d"%s.time_points()],
		["Handling",handling,"%+d"%(-s.penalties)]
	]
	for i in 3:
		var v=values[i]
		var line=pad+Vector2(0,233+43*i)
		h.words(line,v[0],20,h.WHITE,true)
		var font_size=19
		while font_size>12 and h.font.get_string_size(v[1],HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>333: font_size-=1
		h.words(line+Vector2(178,0),v[1],font_size,h.FAINT)
		h.draw_string(h.bold,line+Vector2(515,0),v[2],HORIZONTAL_ALIGNMENT_RIGHT,118,21,h.AMBER if v[2].begins_with("-") else h.MINT)
	h.draw_line(pad+Vector2(0,344),pad+Vector2(636,344),Color("365267"),2)
	h.words(pad+Vector2(0,382),"%d kg    /    Offset %+.2f m"%[stats.x,stats.y],21,h.MINT,true)
	h.button("list",Rect2(pad+Vector2(402,357),Vector2(234,54)),"M    Manifest",Color("203445"))
	if not s.custom:
		h.words(pad+Vector2(0,443),"CAREER    /    %d of 18 stars"%book.stars(),17,h.AMBER,true)
		for i in 18:
			h.box(Rect2(pad+Vector2(254+i*21,431),Vector2(16,11)),h.AMBER if i<book.stars() else Color("344758"),3)
	else: h.words(pad+Vector2(0,443),"Practice runs leave career records unchanged.",18,h.FAINT)
	var watch=game.replay.available(game)
	h.button("board",Rect2(pad+Vector2(0,474),Vector2(210 if watch else 270,64)),"F    Flight board",Color("203445"),h.WHITE,18)
	if watch: h.button("replay",Rect2(pad+Vector2(220,474),Vector2(167,64)),"Y    Replay",Color("203445"),h.MINT,18)
	var next="E    Next flight" if s.flight<5 and not s.custom else "E    Fly again"
	h.button("yes",Rect2(pad+Vector2(397 if watch else 282,474),Vector2(239 if watch else 354,64)),"Shift complete" if game.results_delay>0 else next,h.MINT,h.NAVY)
