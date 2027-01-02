extends SceneTree
## Paints every page of the lobby with the longest names and biggest numbers and looks for text that runs over other
## text, over an icon, over the edge of its button or off the screen; then puts the cursor on every icon that explains
## itself. No window needed:
## godot --headless --path . --script res://tests/test_layout.gd

var failed := 0
var checks := 0
const SCREENS: Array[Vector2] = [Vector2(1920, 1080), Vector2(1920, 1200), Vector2(2520, 1080)]


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("FAIL  ", what)


func _initialize() -> void:
	Progress.path = "user://test_progress_layout.cfg"
	Progress.keep = false
	await process_frame
	var room := RoomScreen.new()
	var sounds := Sounds.new()
	root.add_child(sounds)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	layer.add_child(room)
	room.set_anchors_preset(Control.PRESET_TOP_LEFT)
	room.beacon = Beacon.new()
	var u := Updater.new()
	room.updater = u
	u.mine = "10.13.10"
	u.newer = "10.14.10"
	u.state = Updater.State.KNOWN
	Progress.perks = Perks.clean([5, 3, 1, 5, 3, 4, 5, 5, 5, 4, 4, 4, 3, 4, 1, 87])
	Progress.gold = 1234567
	Progress.total_kills = 1234567
	Progress.best_time = 754.0
	Progress.deeds = ["rank2", "rank4", "rank5", "minutes5", "win0"]
	for id: StringName in Arsenal.LIST:
		check(ResourceLoader.exists("res://assets/icons/%s.svg" % Look.BORROWED.get(id, str(id))), "%s has an icon" % id)
	var heard := {}
	for list: Array in [Sounds.NEWS.values(), Sounds.BURSTS.values(), Sounds.TAKEN, HeroInfo.KEYS.map(func(key: String) -> String: return "shoot_" + key)]:
		for what in list:
			heard[str(what)] = true
	for hit in RegEx.create_from_string("play\\(&\"([a-z_]+)\"").search_all(FileAccess.get_file_as_string("res://view/sounds.gd")):
		heard[hit.get_string(1)] = true
	for what: String in heard:
		check(ResourceLoader.exists("res://assets/sounds/%s.ogg" % what), "there is a sound called %s" % what)
	Progress.best = {"kills": 7999, "total_kills": 49999, "hard_elites": 24}
	Progress.maps = 2
	for size in SCREENS:
		for people: int in [1, 3, 5]:
			for friend: bool in [false, true]:
				if people == 1 and friend:
					continue
				_fill(room, people, friend)
				for page: int in [RoomScreen.Page.LOBBY, RoomScreen.Page.HEROES, RoomScreen.Page.PLACES, RoomScreen.Page.SMITH, RoomScreen.Page.DEEDS, RoomScreen.Page.CODES, RoomScreen.Page.WAIT, RoomScreen.Page.REPORT]:
					if page == RoomScreen.Page.PLACES and friend:
						continue
					var called := "%s, %d people%s, %dx%d" % [RoomScreen.Page.keys()[page], people, " as a friend" if friend else "", size.x, size.y]
					room.wait_words = "Bağlantı koptu, yeniden deneniyor"
					await _paint(room, size, page, called)
					if page == RoomScreen.Page.REPORT:
						for tab: StringName in [&"guard", &"goals"]:
							room.report["tab"] = tab
							await _paint(room, size, page, "%s, %s" % [called, tab])
						room.report["tab"] = &"damage"
					elif page == RoomScreen.Page.HEROES and people == 1:
						for h in Hero.COUNT:
							room.seats[0]["hero"] = h
							await _paint(room, size, page, called + ", hero %d" % h)
						room.seats[0]["hero"] = 0
					elif page == RoomScreen.Page.SMITH and people == 1:
						for i in Perks.LIST.size():
							room.picked_perk = i
							await _paint(room, size, page, called + ", perk %d" % i)
					elif page == RoomScreen.Page.PLACES and people == 1:
						for m in Maps.LIST.size():
							room.map = m
							room.level = m % 3
							await _paint(room, size, page, called + ", map %d" % m)
						room.map = 0
						room.level = 0
	await _tips(room)
	await _past(room)
	await _tab()
	await _cooldowns()
	await _clock()
	room.hide()                     # its texts must not be counted among those of the run
	await _fallen()
	await _sure()
	room.show()
	_texts(room)
	_arrows()
	u.need = 137628992
	u.got = 101234567
	for size in SCREENS:
		for say: Array in [[Updater.State.LOADING, "Eldeki dosyalara bakılıyor", ""], [Updater.State.READY, "", ""], [Updater.State.FAILED, "", "Yeni sürüm indi ama oyunun klasörüne yazılamadı."], [Updater.State.FAILED, "", "İndirme yarıda kaldı. İnternet bağlantını denetle."]]:
			u.state = say[0]
			u.step = say[1]
			u.why = say[2]
			await _paint(room, size, RoomScreen.Page.UPDATE, "update, state %d, %dx%d" % [u.state, size.x, size.y])
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


## The cursor on every weapon, passive and line after a run, and on every row of the hero page.
func _tips(room: RoomScreen) -> void:
	for people: int in [1, 3, 5]:
		_fill(room, people, false)
		for tab: StringName in [&"damage", &"guard"]:
			room.report["tab"] = tab
			await _paint(room, SCREENS[0], RoomScreen.Page.REPORT, "tips")
			await _point(room, RoomScreen.Page.REPORT, "%s of %d" % [tab, people], 11 * people + 3)
	for h in Hero.COUNT:
		room.seats[0]["hero"] = h
		await _paint(room, SCREENS[0], RoomScreen.Page.HEROES, "tips")
		await _point(room, RoomScreen.Page.HEROES, "hero %d" % h, 3)


func _point(room: RoomScreen, page: int, called: String, least: int) -> void:
	var places := Look.spots.map(func(a: Array) -> Vector2: return (a[0] as Rect2).position + Vector2(9, 9))
	check(places.size() >= least, "%s: %d things explain themselves" % [called, places.size()])
	var without := await _paint(room, SCREENS[0], page, called)
	for at: Vector2 in places:
		room.pointed = at
		var with := await _paint(room, SCREENS[0], page, "%s, cursor at %s" % [called, at])
		check(with != without, "%s: something appears at %s" % [called, at])
	room.pointed = Vector2(-1, -1)


## Old runs: kept, written to a file and read again they show the very same numbers; the list and the pages hold them.
func _past(room: RoomScreen) -> void:
	Progress.past = []
	await _paint(room, SCREENS[0], RoomScreen.Page.HISTORY, "no old runs")
	var runs := []
	for people: int in [5, 1, 3, 2, 4]:
		for friend: bool in [false, true]:
			_fill(room, people, friend and people > 1)
			var sim: RunSim = room.report["sim"]
			if people == 2:
				sim.phase = RunSim.Phase.PLAYING          # left halfway
			var was := Past.note(sim, room.me, room.report["names"])
			var f := ConfigFile.new()
			f.set_value("past", "runs", [was])
			var g := ConfigFile.new()
			g.parse(f.encode_to_text())
			var back := Past.clean(g.get_value("past", "runs", []))
			check(back.size() == 1 and back[0] == was, "%d people come back from the file as they were" % people)
			var again := Past.revive(back[0])
			for i in people:
				var a := sim.players[i]
				var b := again.players[i]
				check(a.hero == b.hero and a.level == b.level and a.kills == b.kills and a.ranks == b.ranks and a.weapons == b.weapons and a.passives == b.passives and a.healed.size() == b.healed.size(), "%d of %d: the same hero with the same things" % [i, people])
				check(absf(Report.total(again, i) - Report.total(sim, i)) < 20.0 and absf(Report.care_total(a.warded) - Report.care_total(b.warded)) < 20.0 and absf(Past.dealt(was["players"][i]) - Report.total(sim, i)) < 20.0, "%d of %d: the same damage and protection" % [i, people])
			if people != 2:
				check(Perils.verdict(again) == Perils.verdict(sim) or sim.phase == RunSim.Phase.WON, "and the king had as much health left")
				check(Perils.line(again, 0) == Perils.line(sim, 0), "and the same one brought me down")
			was["when"] = int(Time.get_unix_time_from_system()) - runs.size() * 50000
			runs.append(was)
	for n in 130:
		runs.append(runs[n % 10])
	Progress.past = Past.clean(runs)
	check(Progress.past.size() == Past.KEPT, "only so many are kept")
	var f := ConfigFile.new()
	f.set_value("past", "runs", Progress.past)
	var size := f.encode_to_text().length()
	var begun := Time.get_ticks_msec()
	ConfigFile.new().parse(f.encode_to_text())
	print("a full list of old runs: %d KB, read in %d ms" % [size / 1024, Time.get_ticks_msec() - begun])
	for screen in SCREENS:
		for tab in PastPage.TABS.size():
			room.past_tab = tab
			for to: int in [0, 7, 999]:
				room.scroll = to
				await _paint(room, screen, RoomScreen.Page.HISTORY, "old runs, tab %d from %d, %dx%d" % [tab, to, screen.x, screen.y])
		for n in 10:
			room.show_past(Progress.past[n])
			for tab: StringName in [&"damage", &"guard"]:
				room.report["tab"] = tab
				var read := await _paint(room, screen, RoomScreen.Page.PAST, "old run %d, %s, %dx%d" % [n, tab, screen.x, screen.y])
				check("Geçmişe dön".to_lower() in " ".join(read).to_lower().replace("i̇", "i") or read.any(func(t: String) -> bool: return t == Look.caps("Geçmişe dön")), "and the way back is there")
	room.past_tab = 0
	for junk: Variant in [null, 7, {}, [1, "x", {}, {"players": 3}, {"players": []}, {"players": [1]}]]:
		check(Past.clean(junk).is_empty(), "a damaged file is an empty list")
	var odd := Past.clean([{"players": [{"hero": "ninja", "ranks": {"laser": 3, "axes": 99}, "weapons": ["laser", "axes"], "dealt": {"laser": 5, "axes": 7}, "healed": {"moon": 4}}], "map": 77, "level": -4, "slot": 9}])
	var strange := Past.revive(odd[0])
	check(strange.players[0].weapons == ([&"axes"] as Array[StringName]) and strange.players[0].rank(&"axes") == Arsenal.EVOLVED and strange.players[0].healed.is_empty() and Report.total(strange, 0) == 7.0, "what this version does not know is left out")
	Progress.past = odd
	await _paint(room, SCREENS[0], RoomScreen.Page.HISTORY, "a strange old run")
	var noon := 1798804800                  # 1 January 2027, 12:00
	check(Past.date(noon, noon + 60, 0) == "Bugün 12:00" and Past.date(noon, noon + 43200, 0) == "Dün 12:00" and Past.date(noon - 86400 * 4, noon, 0) == "28 Aralık 2026 12:00" and Past.date(noon - 3600 * 13, noon, 10800) == "Bugün 02:00" and Past.date(noon, noon + 86400 * 40, 0) == "1 Ocak 12:00", "days are called by their names")
	Progress.past = []


## Tab: the friends' E and R are there and explain themselves, and nothing covers anything else, whoever is on the screen.
func _tab() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var hud := Hud.new()
	layer.add_child(hud)
	hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hud.names = ["WWWWWWWWWWWWWW", "Ğüşiöçışğü Ayşe", "MMMMMMMMMMMMMM", "Al", "Büyükbabaannem"]
	hud.details = true
	for size in SCREENS:
		for stage in 4:
			var heroes: Array[int] = [0, 1, 11, 6, 10]
			var sim := RunSim.new(1, heroes)
			sim.time = 100.0
			for p in sim.players:
				p.level = 57 if stage > 0 else 3
				for id: StringName in Arsenal.LIST:
					if Arsenal.kind(id) == Arsenal.Kind.RUNE and p.ranks.size() < 12 * stage:
						p.ranks[id] = 1
				p.ult_wait = 20.0
			if stage > 1:
				sim.quest = Quest.new(Quest.Family.TRIAL, Quest.SLAYER, Vector2.ZERO, 300.0)
				sim.quest.taken = true
				for uid in 2:
					sim.horde.spawn(EnemyTypes.WARLORD, Vector2(uid * 5, 0), 100.0)
			hud.sim = sim
			hud.size = size
			hud.queue_redraw()
			await process_frame
			await process_frame
			var called := "Tab, %dx%d, stage %d" % [size.x, size.y, stage]
			var boxes := BuildPanel.covers(sim, 0, size).filter(func(r: Rect2) -> bool: return r.has_area())
			var over := []
			for i in boxes.size():
				if not Rect2(Vector2.ZERO, size).encloses(boxes[i]):
					over.append("%s is off the screen" % boxes[i])
				for r: Rect2 in boxes.slice(0, i) + Hud.busy(sim, size).filter(func(b: Rect2) -> bool: return b.position.y < 400.0):
					if r.intersects(boxes[i]):
						over.append("%s over %s" % [boxes[i], r])
			check(over.is_empty(), "%s: %s" % [called, over])
			for id in Arsenal.PASSIVES:
				check(Look.spots.any(func(s: Array) -> bool: return s[1] == id and Rect2(24, 96, 364, 656).encloses(s[0])), "%s: %s lies in the list of evolutions" % [called, id])
			for id: StringName in BuildPanel.NUMBERS:
				var said := Tip.about(sim, 0, id, 0)
				check(Look.spots.any(func(s: Array) -> bool: return s[1] == id) and said["title"] == BuildPanel.NUMBERS[id]["name"] and str(said["text"]).length() > 20, "%s: the cursor explains %s" % [called, id])
			for i in range(1, 5):
				check(BuildPanel.switch_at(sim, 0, size, BuildPanel.switch_box(size, i - 1).get_center()) == i, "%s: a click on his switch means friend %d" % [called, i])
				for id: StringName in BuildPanel.SWITCH:
					check(str(Tip.about(sim, i, id, 0)["text"]).length() > 20, "%s: the cursor explains %s" % [called, id])
				var mine := Look.spots.filter(func(s: Array) -> bool: return s[3] == i)
				var ids := mine.map(func(s: Array) -> StringName: return s[1])
				check(&"fx_on" in ids, "%s: friend %d has a switch for his effects" % [called, i])
				check(Arsenal.HERO_SKILL[heroes[i]] in ids and Arsenal.HERO_ULT[heroes[i]] in ids, "%s: E and R of friend %d are there" % [called, i])
				check(mine.all(func(s: Array) -> bool: return BuildPanel._friend_box(size, i - 1).encloses(s[0])), "%s: everything of friend %d lies in his box" % [called, i])
				for a in mine.size():
					for b in a:
						check(not (mine[a][0] as Rect2).intersects(mine[b][0]), "%s: %s and %s of friend %d side by side" % [called, mine[a][1], mine[b][1], i])
	layer.queue_free()


## The question before leaving fits into its window, whatever it adds.
func _sure() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var ask := Ask.new()
	layer.add_child(ask)
	ask.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for more: String in ["", "Bu tur yarıda kalır. Bulduğun altın senindir.", "Odayı sen kurdun: arkadaşların için de kapanır."]:
		for size in SCREENS:
			ask.ask("Oyundan çıkmak istediğine emin misin?", more, "Oyundan çık", func() -> void: pass)
			ask.size = size
			Look.written = []
			ask.queue_redraw()
			await process_frame
			await process_frame
			var window := Rect2(size * 0.5 - Vector2(330, 118), Vector2(660, 236))
			var out := (Look.written as Array).filter(func(w: Array) -> bool: return not window.grow(-20).encloses(w[0]))
			var over := []
			for i in Look.written.size():
				for j in i:
					if Look.written[i][1] != Look.written[j][1] and (Look.written[i][0] as Rect2).intersects(Look.written[j][0]):
						over.append(Look.written[i][1])
			check(Look.written.size() >= 3 and out.is_empty() and over.is_empty(), "the question before leaving, %dx%d: %s %s" % [size.x, size.y, out, over])
			Look.written = null
	layer.queue_free()


## Every weapon that takes its time, and E and R, say on their picture how many seconds are left, and it is true.
func _cooldowns() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var hud := Hud.new()
	layer.add_child(hud)
	hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hud.names = ["Al", "Ayşe"]
	var sim := RunSim.new(1, [Hero.MONK, Hero.MAGE])
	sim.time = 100.0
	var p := sim.players[0]
	for id: StringName in [&"bell", &"daggers", &"icearmor", &"frost"]:
		Upgrades.apply(p, id)
	p.level = 20
	p.haste = 1.25
	p.gear_wait[&"bell"] = 45.0
	p.gear_wait[&"daggers"] = 1.0
	p.gear_wait[&"icearmor"] = 10.0
	p.gear_wait[&"frost"] = 0.1
	p.ult_wait = 50.0
	p.skill_wait = 4.0
	p.charges = 1
	sim.players[1].level = 20
	sim.players[1].ult_wait = 31.0
	sim.players[1].skill_wait = 2.0
	hud.sim = sim
	for tab: bool in [false, true]:
		hud.details = tab
		for size in SCREENS:
			for iced: bool in [false, true]:
				p.ice_ready = iced
				hud.size = size
				hud.queue_redraw()
				await process_frame
				Look.written = []
				hud.queue_redraw()
				await process_frame
				await process_frame
				var all := []
				for n in range(Look.written.size() - 1, -1, -1):    # the last painting: there may have been several by now
					if Look.written[n][2] == hud and Look.written[n] not in all:
						all.push_front(Look.written[n])
				Look.written = null
				var on := func(whose: int, id: StringName) -> Array:
					var at: Array = Look.spots.filter(func(s: Array) -> bool: return s[1] == id and s[3] == whose and (s[0] as Rect2).size.x < 70.0)
					return [] if at.is_empty() else all.filter(func(w: Array) -> bool: return (at[0][0] as Rect2).has_point((w[0] as Rect2).get_center())).map(func(w: Array) -> String: return w[1])
				var called := "%dx%d%s" % [size.x, size.y, ", Tab" if tab else ""]
				var want := {&"bell": ["36", "1"], &"daggers": ["1"], &"icearmor": ["1"] if iced else ["8", "1"], &"frost": ["1"], Arsenal.HERO_SKILL[Hero.MONK]: ["4", "E"], Arsenal.HERO_ULT[Hero.MONK]: ["40", "R"]}
				for id: StringName in want:
					check(on.call(0, id) == want[id], "%s: %s says %s, not %s" % [called, id, want[id], on.call(0, id)])
				if tab:
					check(on.call(1, Arsenal.HERO_ULT[Hero.MAGE]) == ["31", "R"] and on.call(1, Arsenal.HERO_SKILL[Hero.MAGE]) == ["2", "E"], "%s: so do the friend's E and R: %s" % [called, [on.call(1, Arsenal.HERO_ULT[Hero.MAGE]), on.call(1, Arsenal.HERO_SKILL[Hero.MAGE])]])
				var mine: Array = all.filter(func(w: Array) -> bool: return Rect2(size.x * 0.5 - 245.0, size.y - 120.0, 540, 62).encloses(w[0]))
				var over := []
				for i in mine.size():
					for j in i:
						if (mine[i][0] as Rect2).intersects(mine[j][0]):
							over.append([mine[i], mine[j]])
				check(over.is_empty(), "%s: no figure lies on another: %s" % [called, over])
	# And what it says comes true, for R also with the rune that makes it quicker.
	p.ranks[&"echo"] = 1
	p.ult_wait = 27.0
	check(is_equal_approx(p.recovery(), 1.25 * 1.35), "the rune makes E and R recover quicker")
	sim.tick([PlayerCommand.new(), PlayerCommand.new()] as Array[PlayerCommand])
	check(absf(27.0 / 1.6875 - p.ult_wait / p.recovery() - RunSim.TICK) < 0.001, "a tick is a tick off what R says")
	sim.tides = false
	sim.spawn_budget = -1e6
	var ticks := 0
	var said := Look.pause_left(p, &"bell")
	while sim.warnings_bell.is_empty() and ticks < 60 * 60:
		for one in sim.players:
			one.hp = one.max_hp
			one.xp = 0                      # nobody stops to choose a card
		sim.tick([PlayerCommand.new(), PlayerCommand.new()] as Array[PlayerCommand])
		ticks += 1
	check(absf(ticks / 60.0 - said) < 0.3, "the bell rings when it said: %.1f and %.1f s" % [said, ticks / 60.0])
	layer.queue_free()
	await process_frame


## What stands under the clock in a wave, in the pause after it and before the king: nothing over anything else.
func _clock() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var sim := RunSim.new(1, [0, 1, 2])
	var view := RunView.new(sim)
	root.add_child(view)
	var hud := Hud.new()
	hud.sim = sim
	hud.view = view
	hud.names = ["WWWWWWWWWWWWWW", "Ğüşiöçışğü Ayşe", "MMMMMMMMMMMMMM"]
	layer.add_child(hud)
	hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for map in Maps.LIST.size():
		sim.map = map
		for at: float in [10.0, 55.0, 355.0, 585.0, 599.0]:
			sim.time = at
			for size in SCREENS:
				hud.size = size
				await process_frame
				Look.written = []
				hud.queue_redraw()
				await process_frame
				await process_frame
				var top: Array = Look.written.filter(func(w: Array) -> bool: return absf((w[0] as Rect2).get_center().x - size.x * 0.5) < 300.0 and (w[0] as Rect2).end.y < 130.0)
				Look.written = null
				var over := []
				for i in top.size():
					for j in i:
						if top[i][1] != top[j][1] and (top[i][0] as Rect2).intersects(top[j][0]):
							over.append([top[i], top[j]])
				var calm: bool = top.any(func(w: Array) -> bool: return str(w[1]).begins_with("Nefes al"))
				check(top.size() >= 1 and over.is_empty() and calm == (at in [55.0, 355.0]), "under the clock at %d s, map %d, %dx%d: %s" % [at, map, size.x, size.y, over if over else top])
	layer.queue_free()
	view.queue_free()
	await process_frame


## Down: what is written about it lies below the quest and the bars of the kings, and so does the line while I watch a friend.
func _fallen() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	for knights in 5:
		var heroes: Array[int] = [0, 1, 11, 6, 10]
		var sim := RunSim.new(1, heroes)
		sim.quest = Quest.new(Quest.Family.TRIAL, Quest.SLAYER, Vector2.ZERO, 0.0)
		sim.quest.taken = true
		for uid in knights:
			sim.horde.spawn(EnemyTypes.WARLORD, Vector2(uid * 5, 0), 100.0)
		for i in 5:
			sim.players[i].pos = Vector2(i * 3, 0)       # all in sight: no arrows
		sim.players[0].alive = false
		sim.players[0].returns_in = 88.0
		sim.players[0].felled_by = &"brute"
		var view := RunView.new(sim)
		root.add_child(view)
		var team := TeamView.new()
		team.sim = sim
		team.view = view
		team.names = ["WWWWWWWWWWWWWW", "Ğüşiöçışğü Ayşe", "MMMMMMMMMMMMMM", "Al", "Büyükbabaannem"]
		layer.add_child(team)
		team.set_anchors_preset(Control.PRESET_TOP_LEFT)
		view.down_for = 1.0
		for watching: bool in [false, true]:
			if watching:
				view.watch_next()
				check(view.eye() == 1, "a friend is watched")
			for size in SCREENS:
				team.size = size
				await process_frame
				Look.written = []
				team.queue_redraw()
				await process_frame
				await process_frame
				var over := []
				var read := 0
				for w: Array in Look.written:
					if absf((w[0] as Rect2).get_center().x - size.x * 0.5) < 330.0:
						read += 1
						for r in Hud.busy(sim, size, 0):
							if r.intersects(w[0]):
								over.append("%s over %s" % [w[1], r])
				Look.written = null
				check(read >= 3 and over.is_empty(), "down, %d bars, watching %s, %dx%d: %d texts, %s" % [knights, watching, size.x, size.y, read, over])
		team.queue_free()
		view.queue_free()
		await process_frame
	layer.queue_free()


## Friends out of sight all around, four of them at a time: their arrows keep off each other, the quest, the kings and the map,
## what is said above my own panel, and the Tab panels.
func _arrows() -> void:
	for size in SCREENS:
		for stage in 5:
			var sim := RunSim.new(1, [0, 1, 2, 3, 4])
			if stage > 0:
				sim.quest = Quest.new(Quest.Family.TRIAL, Quest.SLAYER, Vector2.ZERO, 300.0)
				sim.quest.taken = stage > 1
			if stage > 2:
				for uid in 2:
					sim.horde.spawn(EnemyTypes.WARLORD, Vector2(uid * 5, 0), 100.0)
			if stage > 3:
				sim.players[0].boon = Boons.LIST.keys()[0]
				sim.players[0].sacks = 1
			var area := Rect2(Vector2(60, 110), size - Vector2(120, 230))
			var over := []
			for turn in 72:
				var full := Hud.busy(sim, size, 0)
				if stage > 3:
					full.append_array(BuildPanel.covers(sim, 0, size))
				else:
					full.append(Rect2(size.x - 200, 174, 200, 432))
				for friend in 4:
					var way := Vector2.from_angle(turn * TAU / 72.0 + friend * [0.0, 0.05, 0.3][turn % 3]) * 3000.0
					var tip := area.get_center() + way * minf(area.size.x * 0.5 / maxf(absf(way.x), 0.001), area.size.y * 0.5 / maxf(absf(way.y), 0.001))
					var at := TeamView.free_place(tip, way.normalized(), 150.0, area, full)
					var box := TeamView._covered(at, way.normalized(), 150.0)
					if full.any(func(r: Rect2) -> bool: return r.intersects(box)) or not Rect2(Vector2.ZERO, size).encloses(box):
						over.append("%d/%d" % [turn * 5, friend])
					full.append(box)
			check(over.is_empty(), "friends' arrows, %dx%d, stage %d: %s" % [size.x, size.y, stage, over])


## Nothing anybody can carry or be helped by is without words, at any rank.
func _texts(room: RoomScreen) -> void:
	var sim: RunSim = room.report["sim"]
	for id: StringName in Arsenal.LIST.keys() + Care.LIST.keys() + Boons.LIST.keys() + [Care.PASSIVE]:
		for rank in range(0, (Arsenal.top(id) if Arsenal.LIST.has(id) else 1) + 1):
			var says := Tip.about(sim, 0, id, rank)
			check(str(says["title"]).length() > 2 and str(says["text"]).length() > 5, "%s at %d has an explanation" % [id, rank])
	check(Tip.total("Azami can +25", 4) == "Azami can +100" and Tip.total("Saniyede +0,6 can", 3) == "Saniyede +1,8 can" and Tip.total("Silahlar ve yetenekler %6 hızlanır", 5) == "Silahlar ve yetenekler %30 hızlanır", "a passive's total counts every rank")


func _fill(room: RoomScreen, people: int, friend: bool) -> void:
	var names := ["WWWWWWWWWWWWWW", "Ğüşiöçışğü Ayşe", "MMMMMMMMMMMMMM", "Al", "Büyükbabaannem"]
	var seats := []
	var heroes: Array[int] = []
	for i in people:
		seats.append({"name": names[i], "hero": (i * 2 + 5) % Hero.COUNT, "state": (i + 1) % 4})
		heroes.append((i * 2 + 5) % Hero.COUNT)
	room.seats = seats
	room.me = 1 if friend else 0
	room.hosting = not friend
	room.party = people > 1
	room.open = people > 1 and not friend
	room.opened = 2
	room.maps = 2
	room.codes = [["ABCD-EFGH-JKMNP", "İnternet kodu"], ["ABCD-EFGH-JKMNP", "Tailscale"], ["ABCD-EFGH-JKMNP", "Aynı ev ağı"]] if room.open else []
	room.door = "Modem kapıyı açmadı. UDP 24680 kapısını elle yönlendir, odayı başka biri kursun ya da ortak bir VPN kullanın."
	room.gossip.assign(["WWWWWWWWWWWWWW odaya girdi", "MMMMMMMMMMMMMM odadan çıktı"])
	room.beacon.rooms.assign([{"name": "WWWWWWWWWWWWWW", "players": 4, "running": true, "seconds": 599, "same": true, "flags": 1, "map": 1, "level": 1, "version": "0.11.0"},
			{"name": "MMMMMMMMMMMMMM", "players": 4, "running": false, "seconds": 0, "same": true, "flags": 0, "map": 1, "level": 1, "version": "0.11.0"},
			{"name": "Eski", "players": 4, "running": false, "seconds": 0, "same": false, "flags": 0, "map": 1, "level": 1, "version": "0.11.0"}])
	room.beacon.visitors.assign([{"ip": "1", "name": "WWWWWWWWWWWWWq"}])
	var sim := RunSim.new(3, heroes, [], 2, 1)
	sim.time = 754.0
	sim.phase = RunSim.Phase.WON if friend else RunSim.Phase.LOST
	sim.boss = Boss.new(1, 600.0, people, 2, 1)
	sim.horde.hp[Boss.INDEX] = sim.boss.max_hp
	for i in people:
		var p := sim.players[i]
		p.felled_by = &"chain"
		p.level = 57
		p.kills = 17513
		p.gold = 12345.0
		for id: StringName in Arsenal.COMMON.slice(i, i + 4) + Arsenal.PASSIVES.slice(0, 6):
			for k in Arsenal.top(id):
				Upgrades.apply(p, id)
		for id: StringName in p.weapons + [Arsenal.HERO_SKILL[p.hero], Arsenal.HERO_ULT[p.hero], &"powder", &"dragonfire", &"thorns", &"phoenix"]:
			sim.horde.tally[i * Horde.SOURCES + Arsenal.index(id)] = 12345678.0 / (1.0 + Arsenal.index(id) % 7)
		# As many sources as anybody can have, then fewer and fewer; the last player has none.
		var left := 24 if i == 0 else 9 if i == 1 else 3 if i < 4 else 0
		for id: StringName in ([Care.PASSIVE, &"smith_regen", &"aegis", &"juggernaut", Arsenal.HERO_SKILL[p.hero], Arsenal.HERO_ULT[p.hero], &"trail", &"icearmor"] + Care.LIST.keys() + Arsenal.PASSIVES).slice(0, left):
			p.healed[id] = 123456.0 / (1.0 + p.healed.size())
			p.warded[id] = 234567.0 / (1.0 + p.warded.size())
		p.healed_friends = 123456.0 if i % 2 == 0 else 0.0
	var fresh: Array[Dictionary] = [Progress.DEEDS[3], Progress.DEEDS[26]]
	room.report = {"sim": sim, "slot": room.me, "names": names, "fresh": fresh, "tab": &"damage"}


## Returns everything that was written.
func _paint(room: RoomScreen, size: Vector2, page: int, called: String) -> Array:
	room.page = page as RoomScreen.Page
	room.visible = true
	room.size = size
	room.notice_left = 0.0
	Look.written = null
	await process_frame
	Look.written = []
	room.queue_redraw()
	await process_frame
	await process_frame
	var all: Array = Look.written
	Look.written = null
	var screen := Rect2(Vector2.ZERO, size)
	var seen := {}
	var kept := []
	for w: Array in all:
		var r: Rect2 = w[0]
		var key := "%s %s" % [r, w[1]]
		if seen.has(key) or str(w[1]).strip_edges() == "":
			continue
		seen[key] = true
		kept.append(w)
	var bad := []
	for i in kept.size():
		var a: Rect2 = kept[i][0]
		if not screen.grow(1.0).encloses(a):
			bad.append("off the screen: '%s' %s" % [kept[i][1], a])
		for j in i:
			var b: Rect2 = kept[j][0]
			var cut := a.intersection(b)
			if cut.size.x > 3.0 and cut.size.y > 4.0:
				bad.append("'%s' over '%s'" % [kept[i][1], kept[j][1]])
		for spot: Array in Look.spots:            # an icon of somebody's kit: only its own rank may stand on it
			var icon: Rect2 = spot[0]
			if room.pointed.x < 0.0 and icon.size.x < 50.0 and icon.intersects(a) and (a.position.x < icon.position.x - 2.0 or a.end.x > icon.end.x + 2.0):
				bad.append("'%s' over the icon of %s" % [kept[i][1], spot[1]])
	check(bad.is_empty(), "%s: %s" % [called, "; ".join(bad.slice(0, 6))])
	check(all.size() > 5, "%s has something to read" % called)
	return kept.map(func(w: Array) -> String: return str(w[1]))

