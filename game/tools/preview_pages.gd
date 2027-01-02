extends SceneTree
## Pictures of every lobby page and of the screens around a run, with a party of three. Needs a window:
## godot --path . --windowed --resolution 1920x1080 --script res://tools/preview_pages.gd -- <folder> [page ...]
## "tips" with a page, e.g. "report1 tips": also the cursor on some of its icons, tip_<page>_<n>.png

var folder := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	Progress.path = "user://preview_pages.cfg"
	Progress.keep = false
	Progress.volume = 0.0
	Progress.music = 0.0
	await process_frame
	root.add_child(Sounds.new())
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var room := RoomScreen.new()
	layer.add_child(room)
	Progress.perks = Perks.clean([1, 2, 1, 1, 1, 2, 1, 5, 3, 1, 2, 0, 0, 1, 0, 3])
	Progress.gold = 1156
	Progress.total_kills = 57936
	Progress.best_time = 579.0
	Progress.maps = 1
	Progress.deeds = ["rank2", "rank4", "rank5", "minutes5", "chests3", "passives3", "level20", "kills1500", "trial1", "boons2", "passives4", "task1", "evolve1", "knight", "kills8000", "total50k"]
	for i in Stones.KEYS.size():                 # some of every tier, some not found yet
		if i % 5 != 3:
			Progress.stones[str(Stones.KEYS[i])] = 1 + (i * 5) % 7
	for h in Hero.COUNT:
		Progress.set_build(h, Stones.suggest(h, Progress.tiers()))
	Progress.new_stones = ["opal"]
	Progress.best = {"kills": 7513, "total_kills": 57936, "minutes": 9, "evolutions": 3, "quests": 3, "hard_elites": 11}
	var seats := [{"name": "Deniz", "hero": Hero.MAGE, "state": 0}, {"name": "Ahmet", "hero": Hero.WARRIOR, "state": Wire.Seat.READY}, {"name": "Zeynep", "hero": Hero.PRIEST, "state": Wire.Seat.SMITH}]
	room.beacon = Beacon.new()
	room.beacon.rooms.assign([{"name": "Mehmet", "players": 2, "running": false, "seconds": 0, "same": true, "flags": 0, "map": 1, "level": 0, "version": "0.11.0", "ip": "1", "port": 1, "secret": 1},
			{"name": "Elif", "players": 3, "running": true, "seconds": 452, "same": true, "flags": 0, "map": 0, "level": 0, "version": "0.11.0", "ip": "1", "port": 1, "secret": 2}])
	room.beacon.visitors.assign([{"ip": "1", "name": "Burak"}])
	room.codes = [["8DK2-61GX-0R4TM", "Tailscale"], ["R2M0-0AP0-C1YTM", "Aynı ev ağı"]]
	room.door = "Modem kapıyı açtı. İnternet kodunu arkadaşlarına gönder."
	room.maps = 1
	room.name_box.text = "Deniz"
	room.gossip.assign(["Ahmet odaya girdi", "Zeynep odaya girdi"])
	for alone: bool in [true, false]:
		room.seats = [seats[0]] if alone else seats
		room.party = not alone
		room.open = not alone
		if alone:
			await _shot(room, RoomScreen.Page.LOBBY, "lobby_alone")
	for h in range(1, Hero.COUNT):
		seats[0]["hero"] = h
		if "heroes" in args:
			await _shot(room, RoomScreen.Page.LOBBY, "lobby_hero%d" % h)
	if "live" in args:                       # the hero page over time: weapon, E, R
		room.go(RoomScreen.Page.HEROES)
		for h: int in Array(args.slice(args.find("live") + 1)).map(func(a: String) -> int: return HeroInfo.KEYS.find(a)):
			seats[0]["hero"] = h
			for k in 3:
				await create_timer([1.6, 1.6, 2.7][k]).timeout
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/live%d_%d.png" % [folder, h, k])
	seats[0]["hero"] = Hero.MAGE
	await _shot(room, RoomScreen.Page.LOBBY, "lobby")
	await _shot(room, RoomScreen.Page.HEROES, "heroes")
	for h in Hero.COUNT:                     # "who3": what he can do, "bag3": the stones
		room.looked = -1
		seats[0]["hero"] = h
		room.stones_open = false
		await _shot(room, RoomScreen.Page.HEROES, "who%d" % h)
		room.stones_open = true
		room.stone_at = Stones.KEYS[h]
		await _shot(room, RoomScreen.Page.HEROES, "bag%d" % h)
	seats[0]["hero"] = Hero.MAGE
	await _shot(room, RoomScreen.Page.PLACES, "places")
	await _shot(room, RoomScreen.Page.SMITH, "smith")
	await _shot(room, RoomScreen.Page.DEEDS, "deeds")
	await _shot(room, RoomScreen.Page.CODES, "codes")
	var u := Updater.new()
	room.updater = u
	u.newer = "0.13.1"
	u.state = Updater.State.KNOWN
	await _shot(room, RoomScreen.Page.LOBBY, "newer")
	for n in 3:
		u.state = [Updater.State.LOADING, Updater.State.READY, Updater.State.FAILED][n]
		u.step = "İndiriliyor"
		u.need = 370829
		u.got = 231000
		u.why = "İndirme yarıda kaldı. İnternet bağlantını denetle."
		await _shot(room, RoomScreen.Page.UPDATE, "update%d" % n)
	u.newer = ""
	for n in 12:                             # old runs and one of them opened again
		var some: Array[int] = []
		for i in 1 + n * 3 % 5:
			some.append((n + i * 3) % Hero.COUNT)
		var old := RunSim.new(n, some, [], n % 3, n % 4)
		old.time = 200.0 + n * 47
		old.phase = [RunSim.Phase.LOST, RunSim.Phase.WON, RunSim.Phase.LOST, RunSim.Phase.PLAYING][n % 4]
		for i in some.size():
			old.players[i].kills = 900 + n * 431
			old.horde.tally[i * Horde.SOURCES + Arsenal.index(Arsenal.HERO_WEAPON[some[i]])] = 63000.0 * (n + 1)
		var kept := Past.note(old, 0, ["Deniz", "Ahmet", "Zeynep", "Burak", "Elif"])
		kept["when"] -= n * 30000
		Progress.past.append(kept)
	await _shot(room, RoomScreen.Page.HISTORY, "history")
	room.show_past(Progress.past[1])
	await _shot(room, RoomScreen.Page.PAST, "past")
	room.calling = room.beacon.rooms[0]
	await _shot(room, RoomScreen.Page.LOBBY, "call")
	room.calling = {}
	for people: int in [1, 3, 5]:
		if args.size() == 1 or "report%d" % people in args or "guard%d" % people in args:
			await _report(room, people)
	quit()


func _shot(room: RoomScreen, page: int, called: String) -> void:
	var wanted := OS.get_cmdline_user_args().slice(1)
	if not wanted.is_empty() and not called in wanted and not (called.begins_with("lobby_hero") and "heroes" in wanted):
		return
	room.go(page as RoomScreen.Page)
	await create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, called])
	if "tips" in wanted:
		var spots := Look.spots.map(func(a: Array) -> Rect2: return a[0])
		for n in spots.size():
			if n % maxi(spots.size() / 6, 1) == 0 or n == spots.size() - 1:
				room.pointed = (spots[n] as Rect2).position + Vector2(18, 18)
				await create_timer(0.1).timeout
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/tip_%s_%02d.png" % [folder, called, n])
		room.pointed = Vector2(-1, -1)


## A run played by bots for some minutes, then its results.
func _report(room: RoomScreen, people: int) -> void:
	var heroes: Array[int] = []
	heroes.assign([Hero.MAGE, Hero.WARRIOR, Hero.PRIEST, Hero.SHAMAN, Hero.ROGUE].slice(0, people))
	var sim := RunSim.new(7, heroes)
	var bots := range(people).map(func(i: int) -> Bot: return Bot.new(i + 1, 2.0))
	for k in 60 * 240:
		var c: Array[PlayerCommand] = []
		for i in people:
			var one: PlayerCommand = bots[i].decide(sim, i) if sim.phase == RunSim.Phase.PLAYING and sim.players[i].alive else PlayerCommand.new()
			if not sim.players[i].offers.is_empty():
				one.pick = bots[i].like(sim, i) + 1
			c.append(one)
			if sim.players[i].alive and sim.players[i].hp < sim.players[i].max_hp * 0.35:
				sim.players[i].hp = sim.players[i].max_hp * 0.6
		sim.tick(c)
	sim.phase = RunSim.Phase.LOST if people != 3 else RunSim.Phase.WON
	var names := ["Deniz", "Ahmet", "Zeynep", "Burak", "Elif"].slice(0, people)
	room.seats = range(people).map(func(i: int) -> Dictionary: return {"name": names[i], "hero": heroes[i], "state": Wire.Seat.REPORT if i != 1 else Wire.Seat.CHOOSING})
	room.party = people > 1
	var fresh: Array[Dictionary] = [Progress.DEEDS[14]]
	room.report = {"sim": sim, "slot": 0, "names": names, "fresh": fresh, "tab": &"damage"}
	await _shot(room, RoomScreen.Page.REPORT, "report%d" % people)
	room.report["tab"] = &"guard"
	await _shot(room, RoomScreen.Page.REPORT, "guard%d" % people)
	if people == 3:
		room.report["tab"] = &"goals"
		await _shot(room, RoomScreen.Page.REPORT, "report%d_goals" % people)
