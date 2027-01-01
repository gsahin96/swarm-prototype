class_name UpdatePage
extends RefCounted
## A newer version is on its way: from which to which, how far it is, and what to do if it does not work.


static func draw(s: RoomScreen, main: Rect2) -> void:
	var u := s.updater
	s.veil(main, false)
	var r := Rect2(main.get_center() - Vector2(390, 190), Vector2(780, 380))
	s.cover(r)
	s.draw_rect(r, Color(0.014, 0.026, 0.04, 0.985))
	s.draw_rect(r, Look.EDGE, false, 2.0)
	var mid := r.get_center().x
	var failed := u.state == Updater.State.FAILED
	s.say(Vector2(mid, r.position.y + 76), "Güncellenemedi" if failed else "Yeni sürüm geliyor", 36, Look.RED if failed else Look.GOLD, HORIZONTAL_ALIGNMENT_CENTER, Look.title())
	s.say(Vector2(mid, r.position.y + 118), "%s   →   %s" % [u.mine, u.newer], 24, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, Look.bold())
	if failed:
		s.tell(Vector2(r.position.x + 40, r.position.y + 168), r.size.x - 80, "%s\nBu sürümle oynayabilirsin, ama yalnızca aynı sürümdeki arkadaşlarınla." % u.why, 21, Look.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		var y := r.end.y - 84
		s.button(&"again", Rect2(r.position.x + 40, y, 220, 50), "Yeniden dene", s.update_asked.emit, 20, Look.GOLD)
		s.button(&"browser", Rect2(r.position.x + 280, y, 220, 50), "Tarayıcıdan indir", func() -> void: OS.shell_open(Updater.HOME + "/latest"), 20)
		s.button(&"later", Rect2(r.position.x + 520, y, 220, 50), "Böyle oyna", s.go.bind(RoomScreen.Page.LOBBY), 20)
		return
	var bar := Rect2(r.position.x + 60, r.position.y + 176, r.size.x - 120, 20)
	var share := 1.0 if u.state == Updater.State.READY else float(u.here()) / maxf(u.need, 1.0)
	Look.bar(s, bar, share, Stage.TEAL)
	if u.need == 0 and u.state != Updater.State.READY:           # still looking: a light that wanders
		var at := bar.position.x + (bar.size.x - 120.0) * (0.5 + 0.5 * sin(s.clock * 2.4))
		s.draw_rect(Rect2(at, bar.position.y, 120, bar.size.y), Color(Stage.TEAL, 0.5))
	var words := "Yeniden açılıyor" if u.state == Updater.State.READY else u.step
	s.say(Vector2(bar.position.x, bar.end.y + 36), words, 20, Look.DIM)
	if u.need > 0 and u.state == Updater.State.LOADING:
		s.say(Vector2(bar.end.x, bar.end.y + 36), "%s / %s" % [amount(u.here()), amount(u.need)], 20, Look.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, Look.bold())
	if u.state == Updater.State.LOADING:
		s.button(&"later", Rect2(mid - 110, r.end.y - 84, 220, 50), "Şimdi değil", s.back, 20)


## 1234567 -> "1,2 MB"
static func amount(bytes: int) -> String:
	if bytes < 100000:
		return "%d KB" % ceili(bytes / 1000.0)
	return ("%.1f MB" % (bytes / 1000000.0)).replace(".", ",")
