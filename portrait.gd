extends RefCounted
# Stack the same commands in one column on tall phone windows.
const Career=preload("res://career.gd")
const PANEL=Color("091623fa")
const ROW=Color("172c40")
const SELECT=Color("17433f")

static func panel(ui,title):
	var x=ui.size.x*.5-357
	var y=ui.size.y*.5-576
	ui.draw_rect(Rect2(Vector2.ZERO,ui.size),Color("020b1699"))
	ui.box(Rect2(x,y,714,1152),PANEL,26)
	ui.words(Vector2(x+32,y+65),title,37,ui.WHITE,true)
	ui.button("cancel",Rect2(x+508,y+24,174,70),"Back",ROW,ui.WHITE,24)
	return Vector2(x+32,y)

static func board(ui):
	var origin=panel(ui,"Flight board")
	var x=origin.x
	var y=origin.y
	var book=ui.root.career
	ui.words(Vector2(x,y+123),"STAND 07     /     %d OF 18 STARS"%book.stars(),22,ui.AMBER,true)
	for i in 6:
		var f=Career.FLIGHTS[i]
		var yy=y+151+i*94
		var r=Rect2(x,yy,650,86)
		ui.buttons["flight"+str(i)]=r
		ui.box(r,SELECT if ui.selected==i else ROW)
		var available=i<=book.unlocked()
		ui.words(Vector2(x+20,yy+37),f.id,23,ui.MINT if available else ui.FAINT,true)
		ui.words(Vector2(x+20,yy+67),f.sky,21,ui.FAINT)
		ui.words(Vector2(x+175,yy+37),f.name,24,ui.WHITE if available else ui.FAINT,true)
		ui.words(Vector2(x+175,yy+67),f.route,21,ui.FAINT)
		var rank=book.records.get(f.id,[0])[0]
		ui.words(Vector2(x+525,yy+51),"%d / 3"%rank if rank else ("Open" if available else "Locked"),22,ui.AMBER if rank else ui.FAINT,true)
	var f=Career.FLIGHTS[ui.selected]
	var type="AT-44" if ui.selected in [2,4,5] else "767-300F"
	ui.words(Vector2(x,y+761),"%s    /    %02d:%02d    /    %d kg"%[type,f.limit/60,f.limit%60,f.mass[3]+f.mass[4]+f.mass[5]],25,ui.MINT,true)
	ui.draw_multiline_string(ui.font,Vector2(x,y+810),f.brief,HORIZONTAL_ALIGNMENT_LEFT,645,24,-1,ui.WHITE)
	var record=book.records.get(f.id)
	if not book.saved or not ui.root.checkpoint.saved:
		ui.words(Vector2(x,y+893),"Local save unavailable   /   Session only",22,ui.AMBER,true)
	elif record:
		ui.words(Vector2(x,y+893),"Best   %d pts    /    %d s"%[record[1],record[2]],22,ui.AMBER)
	else:
		ui.words(Vector2(x,y+893),"Stars for dispatch, on time and no penalties",22,ui.FAINT)
	var slot=ui.root.checkpoint.data
	if not slot.is_empty() and (not ui.root.s.started or ui.root.s.finished):
		if ui.root.resume_selected():
			var stage=slot[1]
			var progress="Inbound "+str(stage) if stage<=3 else ("Exchange "+str(stage-3) if stage<=6 else "Outbound "+str(stage-6))
			ui.words(Vector2(x,y+973),"SAVED    /    "+progress+"    /    %d s elapsed"%ceili(slot[2]*.001),23,ui.MINT,true)
		else:
			ui.button("resume",Rect2(x,y+923,650,83),"Resume "+Career.FLIGHTS[slot[0]].id+"    /    Last secured pallet",SELECT,ui.MINT,24)
	ui.button("custom",Rect2(x,y+1026,257,90),"Custom job",ROW,ui.WHITE,24)
	if ui.selected<=book.unlocked():
		ui.button("action",Rect2(x+273,y+1026,377,90),("Resume " if ui.root.resume_selected() else "Start ")+f.id,ui.MINT,ui.NAVY,26)
	else:
		ui.words(Vector2(x+301,y+1083),"Finish "+Career.FLIGHTS[ui.selected-1].id+" to unlock",23,ui.FAINT,true)

static func planner(ui,labels,values):
	var p=ui.root.dispatch
	var origin=panel(ui,"Custom job")
	var x=origin.x
	var y=origin.y
	ui.words(Vector2(x,y+123),"EX 007    /    UNRANKED    /    TAP TO CHANGE",21,ui.AMBER,true)
	for i in 7:
		var yy=y+151+i*90
		var r=Rect2(x,yy,650,82)
		ui.buttons["option"+str(i)]=r
		ui.box(r,SELECT if p.selected==i else ROW)
		ui.words(Vector2(x+20,yy+52),labels[i],22,ui.FAINT,true)
		ui.words(Vector2(x+198,yy+52),values[i],23,ui.WHITE,true)
		ui.words(Vector2(x+600,yy+51),">",25,ui.MINT,true)
	var weight=p.load_vector()
	ui.words(Vector2(x,y+827),"%d / 7200 kg"%weight.x,30,ui.AMBER if weight.x>7200 else ui.WHITE,true)
	ui.words(Vector2(x+326,y+826),"Offset   %+.2f m"%weight.y,26,ui.AMBER if absf(weight.y)>.4 else ui.WHITE,true)
	ui.box(Rect2(x,y+860,650,17),Color("714634"))
	ui.box(Rect2(x+195,y+860,260,17),Color("28816e"))
	ui.box(Rect2(x+321+clampf(weight.y,-.98,.98)*325,y+847,8,43),ui.WHITE)
	var problem=p.problem()
	ui.draw_multiline_string(ui.font,Vector2(x,y+945),problem if problem!="" else "Load accepted. Instruments require a 9 km/h limit.",HORIZONTAL_ALIGNMENT_LEFT,640,24,-1,ui.AMBER if problem!="" else ui.MINT)
	if problem=="": ui.button("action",Rect2(x,y+1026,650,90),"Start custom job",ui.MINT,ui.NAVY,26)

static func guide(ui):
	var origin=panel(ui,"Ramp guide")
	var x=origin.x
	var y=origin.y
	var rows=ui.handbook.TOUCH_ROWS
	ui.words(Vector2(x,y+123),"SHIFT PAUSED",21,ui.MINT,true)
	for i in rows.size():
		var yy=y+148+i*52
		ui.box(Rect2(x,yy,137,47),ROW)
		ui.draw_string(ui.bold,Vector2(x,yy+34),rows[i][0],HORIZONTAL_ALIGNMENT_CENTER,137,22,ui.WHITE)
		ui.words(Vector2(x+158,yy+34),rows[i][1],23,ui.FAINT)
	ui.box(Rect2(x,y+886,650,230),SELECT)
	var s=ui.root.s
	ui.words(Vector2(x+25,y+943),s.plan(true)[0] if s.busy=="" else "In motion    /    "+s.busy.capitalize(),30,ui.MINT,true)
	ui.draw_multiline_string(ui.font,Vector2(x+25,y+991),ui.handbook.hint(ui.root),HORIZONTAL_ALIGNMENT_LEFT,592,24,-1,ui.WHITE)
