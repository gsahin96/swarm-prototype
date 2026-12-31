extends SceneTree
## Paints every page of the lobby with the longest names and biggest numbers and looks for text that runs over other
## text, over the edge of its button or off the screen. No window needed:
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
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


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
	sim.phase = RunSim.Phase.WON
	for i in people:
		var p := sim.players[i]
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


func _paint(room: RoomScreen, size: Vector2, page: int, called: String) -> void:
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
	check(bad.is_empty(), "%s: %s" % [called, "; ".join(bad.slice(0, 6))])
	check(all.size() > 5, "%s has something to read" % called)

