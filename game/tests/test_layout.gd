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


## Friends out of sight all around, four of them at a time: their arrows keep off each other, the quest, the kings and the map.
func _arrows() -> void:
	for size in SCREENS:
		for stage in 4:
			var sim := RunSim.new(1, [0, 1, 2, 3, 4])
			if stage > 0:
				sim.quest = Quest.new(Quest.Family.TRIAL, Quest.SLAYER, Vector2.ZERO, 300.0)
				sim.quest.taken = stage > 1
			if stage > 2:
				for uid in 2:
					sim.horde.spawn(EnemyTypes.WARLORD, Vector2(uid * 5, 0), 100.0)
			var area := Rect2(Vector2(60, 110), size - Vector2(120, 230))
			var over := []
			for turn in 72:
				var full := Hud.busy(sim, size)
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

