class_name Ask
extends Stage
## One question over everything else: yes or no. Esc means no.

var words := ""
var more := ""                      ## what comes of a yes, may be empty
var yes := ""
var _then := Callable()


func ask(what: String, and_then: String, agree: String, action: Callable) -> void:
	words = what
	more = and_then
	yes = agree
	_then = action
	opened_at = Time.get_ticks_msec()
	glow.clear()
	show()
	queue_redraw()


func agree() -> void:
	hide()
	_then.call()


func _draw() -> void:
	spots.clear()
	area(&"", Rect2(Vector2.ZERO, size))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.005, 0.015, 0.7))
	var wide := 660.0
	var r := Rect2(size * 0.5 - Vector2(wide, 236) * 0.5, Vector2(wide, 236))
	cover(r)
	draw_rect(r, Color(0.014, 0.026, 0.04, 0.985))
	draw_rect(r, Look.EDGE, false, 2.0)
	say_in(wide - 60, Vector2(r.get_center().x, r.position.y + 72), words, 29, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
	if more != "":
		say_in(wide - 60, Vector2(r.get_center().x, r.position.y + 112), more, 20, Look.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	button(&"yes", Rect2(r.get_center().x - 250, r.end.y - 88, 236, 56), yes, agree, 23, Look.RED)
	button(&"no", Rect2(r.get_center().x + 14, r.end.y - 88, 236, 56), "Vazgeç", hide, 23)
