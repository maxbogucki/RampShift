extends SceneTree
func _initialize():
	var s=preload("res://shift.gd").new()
	s.elapsed=204.68
	s.finished=true
	s.places=["store","store","store","air","air","air"]
	var book=preload("res://career.gd").new()
	book.complete(s)
	var reported=str(s.report_seconds())
	var recorded=str(book.records["AX 763"][2])
	print("Reported ",reported," best ",recorded)
	quit(1 if reported!=recorded else 0)
