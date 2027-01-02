extends SceneTree
## Drives the real main scene with key events: godot --headless --path . --script res://tests/test_input.gd

var failed := 0


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed += 0 if ok else 1


func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func tap(code: Key) -> void:
	key(code, true)
	await ticks(3)
	key(code, false)
	await ticks(3)


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


## Clicks a painted button by its name, once the page has been painted.
func click(main: Node, id: StringName) -> bool:
	for k in 3:
		await process_frame
	var done: bool = main.room.press(id)
	for k in 3:
		await process_frame
	return done


## From wherever we are to a fresh run with this hero, by keys.
func play_as(main: Node, code: Key) -> void:
	main._to_lobby()
	await create_timer(0.3).timeout
	await tap(code)
	await tap(KEY_ENTER)


func _initialize() -> void:
	Progress.path = "user://test_progress_input.cfg"      # the rule tests run at the same time
	var main: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.beacon.process_mode = Node.PROCESS_MODE_DISABLED       # friends who play right now must not see this one
	await ticks(20)
	Progress.all_open = true            # after the game has started; the locks have their own check below
	var room: RoomScreen = main.room
	check(room.page == RoomScreen.Page.LOBBY and main.in_lobby and main.sim.time == 0.0, "the game opens in the lobby and waits")
	check(room.seats.size() == 1 and room.hosting and not room.party and not room.open, "alone, with the room closed")
	main._join("not a code")
	await ticks(3)
	check(room.page == RoomScreen.Page.LOBBY and "geçerli" in room.notice, "a wrong code only gets a word")
	check(await click(main, &"picture") and not Progress.rich and root.scaling_3d_scale < 1.0, "a click makes the pictures light")
	check(await click(main, &"picture") and Progress.rich and root.scaling_3d_scale == 1.0, "and another one rich again")
	check(await click(main, &"hero") and room.page == RoomScreen.Page.HEROES, "a click on my name opens the heroes")
	await create_timer(0.3).timeout
	await tap(KEY_2)
	check(main.hero == Hero.ARCHER and room.page == RoomScreen.Page.HEROES, "key 2 takes the archer, and his page stays")
	Progress.all_open = false                 # which would give me every stone
	Progress.stones = {"ruby": 1, "flint": 3, "opal": 6}
	Progress.builds = {}
	check(await click(main, &"tab_stones") and room.stones_open and await click(main, &"socket4") and room.socket_at == 4, "an empty socket waits for a stone")
	check(await click(main, &"stone_opal") and Progress.build(Hero.ARCHER)[4] == &"opal" and room.socket_at == -1, "the next stone goes there")
	check(await click(main, &"stone_flint") and &"flint" in Progress.build(Hero.ARCHER) and not await click(main, &"stone_pearl"), "another one finds its own place, one that was never found does nothing")
	check(await click(main, &"socket4") and not &"opal" in Progress.build(Hero.ARCHER), "a click on a full socket takes the stone out")
	check(await click(main, &"build1") and Progress.build(Hero.ARCHER).count(&"") == 6 and await click(main, &"suggest") and Progress.build(Hero.ARCHER).count(&"") == 3, "the second set is filled for me with the three I have")
	check(await click(main, &"build0") and Progress.build(Hero.ARCHER).count(&"") == 5, "the first is as I left it")
	check(await click(main, &"strip") and Progress.build(Hero.ARCHER).count(&"") == 6 and await click(main, &"stone_flint"), "and can be emptied")
	await tap(KEY_ENTER)
	check(room.page == RoomScreen.Page.LOBBY and main.in_lobby, "Enter goes back to the lobby")
	Progress.all_open = true
	check(await click(main, &"deeds") and room.page == RoomScreen.Page.DEEDS, "the objectives open over the lobby")
	var rows := DeedsPage.list(0, false).size()
	check(rows == Progress.DEEDS.size() and DeedsPage.list(2, false).size() == Hero.COUNT - Progress.FREE.size(), "all of them, or only those that open heroes")
	await tap(KEY_ESCAPE)
	check(room.page == RoomScreen.Page.LOBBY and main.in_lobby, "Esc closes them")
	await tap(KEY_1)
	check(main.hero == Hero.MAGE, "key 1 takes the mage again")
	Progress.socket(Hero.MAGE, 0, &"ruby")
	await tap(KEY_ENTER)
	check(main.sim.players[0].sockets[0] == &"ruby" and main.sim.players[0].stones() == 1, "his stones come along")
	check(not main.in_lobby and not room.visible and main.sim.players[0].hero == Hero.MAGE, "Enter starts a run with him")
	var p: PlayerState = main.sim.players[0]
	var at := p.pos
	var since: int = main.sim.step
	key(KEY_W, true)
	key(KEY_D, true)
	await ticks(30)
	key(KEY_W, false)
	key(KEY_D, false)
	check(p.pos.x > at.x + 1.0 and p.pos.y < at.y - 1.0, "W and D run up and right")
	var speed: float = (p.pos - at).length() / ((main.sim.step - since) * RunSim.TICK)          # a busy computer may lose a tick
	check(absf(speed - p.speed) < 0.6, "diagonal running is not faster (%.1f m/s)" % speed)
	check(not main.auto_aim, "the game starts with mouse aim")
	await tap(KEY_C)
	check(main.auto_aim, "C switches to auto aim")
	var target: Vector2 = main.view.mouse_point()
	await tap(KEY_E)
	check(p.skill_wait > 0.0, "E casts the meteor")
	check(main.sim.meteors.size() == 1 and main.sim.meteors[0]["at"].distance_to(target) < 0.5, "it falls at the cursor, also with auto aim on")
	await tap(KEY_R)
	check(p.ult_wait == 0.0 and not main.ended, "R does nothing before level 6")
	p.level = PlayerState.ULT_LEVEL
	await tap(KEY_R)
	check(p.ult_wait > 0.0, "R casts the ice age once unlocked")
	p.level = 1
	await tap(KEY_ESCAPE)
	var t: float = main.sim.time
	await ticks(20)
	check(main.overlay.visible and main.sim.time == t, "Esc pauses")
	await tap(KEY_ESCAPE)
	await ticks(5)
	check(not main.overlay.visible and main.sim.time > t, "Esc again resumes")
	main.sim.gems.drop(p.pos, p.xp_needed())
	await ticks(10)
	check(main.sim.phase == RunSim.Phase.CHOOSING and main.overlay.visible, "levelling up opens the cards")
	await create_timer(0.4).timeout
	await tap(KEY_2)
	check(p.picks == 1 and not main.overlay.visible, "key 2 picks a card and closes them")
	main.sim.gems.drop(p.pos, p.xp_needed())
	await ticks(10)
	await create_timer(0.4).timeout
	var card: Button = main.overlay.find_children("*", "Button", true, false)[0]
	var at_card := card.get_global_rect().get_center()
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = at_card
		click.global_position = at_card
		root.push_input(click, true)      # local coordinates: the headless window is only 64x64
		await ticks(2)
	check(p.level == 3 and not main.overlay.visible, "clicking a card picks it too")
	var spot: Vector2 = p.pos + Vector2(4, -3)
	var seen: Vector2 = main.view.point_at(main.view.camera.unproject_position(Vector3(spot.x, 0.5, spot.y)))
	check(seen.distance_to(spot) < 0.05, "the cursor maps to the right place in the arena")
	for one: StringName in [&"missiles", &"meteor", &"ice"]:
		main.sim.horde.tally[Arsenal.index(one)] += 400.0
	main.sim.hurt_player(0, 1e6)
	await ticks(5)
	check(main.ended, "dying ends the run")
	await create_timer(2.2).timeout
	check(room.page == RoomScreen.Page.REPORT and room.visible, "and shows the results")
	check(Progress.past.size() == 1 and Progress.past[0]["end"] == "lost" and Progress.past[0]["players"][0]["hero"] == "mage", "the run is kept")
	var dealt := Report.sources(main.sim, 0)
	var sum := 0.0
	for one in dealt:
		sum += one[0]
	check(dealt.size() >= 3 and is_equal_approx(sum, Report.total(main.sim, 0)), "with the damage of every weapon and ability, which adds up (%d)" % dealt.size())
	for tab: StringName in [&"guard", &"goals", &"damage"]:
		check(await click(main, tab) and room.report["tab"] == tab, "the page %s is one click away" % tab)
	await tap(KEY_R)
	check(not main.ended and main.sim.time < 1.0 and main.sim.players[0].alive and not room.visible, "R starts a new run at once")
	main.sim.hurt_player(0, 1e6)
	await create_timer(2.4).timeout
	check(await click(main, &"main") and room.page == RoomScreen.Page.LOBBY and main.in_lobby, "or it goes back to the lobby")
	await tap(KEY_R)
	check(main.in_lobby, "where R does nothing")
	await play_as(main, KEY_2)
	p = main.sim.players[0]
	check(p.hero == Hero.ARCHER and not main.overlay.visible, "to play on with the archer")
	at = p.pos
	await tap(KEY_E)
	await ticks(15)
	check(p.skill_wait > 0.0 and p.pos.distance_to(at) > 4.0, "E makes the archer leap")
	p.level = PlayerState.ULT_LEVEL
	await tap(KEY_R)
	check(main.sim.rains.size() == 1, "R starts the rain of arrows")
	await play_as(main, KEY_3)
	p = main.sim.players[0]
	check(p.hero == Hero.WARRIOR and not main.overlay.visible, "key 3 starts a run with the warrior")
	at = p.pos
	var cursor: Vector2 = main.view.mouse_point()
	await tap(KEY_E)
	await ticks(20)
	check((p.pos - at).normalized().dot((cursor - at).normalized()) > 0.95 and p.pos.distance_to(at) > 6.0, "E charges at the cursor")
	p.level = PlayerState.ULT_LEVEL
	await tap(KEY_R)
	check(p.guard_left > 4.0, "R is the challenge")
	main.sim.victory_at = 0.0
	await create_timer(2.4).timeout
	check(main.ended and main.sim.phase == RunSim.Phase.WON and room.page == RoomScreen.Page.REPORT, "beating the boss shows the results too")
	Progress.all_open = false
	Progress.deeds = []
	main.hero = Hero.MAGE
	await play_as(main, KEY_7)
	check(main.sim.players[0].hero == Hero.MAGE, "a locked hero cannot be chosen")
	Progress.deeds = ["win2"]
	await play_as(main, KEY_7)
	check(main.sim.players[0].hero == Hero.NECROMANCER, "once opened he can")
	Progress.all_open = true
	for more: Array in [[KEY_4, Hero.PRIEST, "priest"], [KEY_5, Hero.ROGUE, "rogue"], [KEY_6, Hero.BARBARIAN, "barbarian"], [KEY_8, Hero.SHAMAN, "shaman"], [KEY_9, Hero.DRUID, "druid"]]:
		await play_as(main, more[0])
		check(main.sim.players[0].hero == more[1] and not main.overlay.visible, "a run with the %s" % more[2])
		await tap(KEY_E)
		check(main.sim.players[0].skill_wait > 0.0, "and E works")
	key(KEY_TAB, true)
	await ticks(3)
	var shown: bool = main.hud.details
	main.hud.queue_redraw()
	await process_frame
	await process_frame
	var spots := Look.spots.size()
	key(KEY_TAB, false)
	await ticks(3)
	check(shown and not main.hud.details, "Tab shows the evolutions as long as it is held")
	check(spots > 20, "and everything on it has an explanation (%d)" % spots)
	p = main.me()
	p.rerolls = 1
	main.sim.gems.drop(p.pos, p.xp_needed())
	await ticks(10)
	await create_timer(0.4).timeout
	check(main.tip.visible and Look.spots.any(func(a: Array) -> bool: return a[1] == p.weapons[0]), "while choosing a card, what he already carries explains itself")
	var cards: Array = p.offers.duplicate()
	await tap(KEY_4)
	check(p.rerolls == 0 and p.offers != cards and p.offers.size() == 3 and main.overlay.visible, "key 4 rolls the dice for other cards")
	await create_timer(0.4).timeout
	await tap(KEY_1)
	check(not main.overlay.visible and not main.tip.visible, "and then one is taken")
	main.me().gold = 40.0
	var purse: int = Progress.gold
	main._break_off()
	check(Progress.gold == purse + 40 and main.in_lobby, "leaving a run halfway keeps its gold")
	Progress.maps = 1
	main._update_room()
	check(await click(main, &"map") and room.page == RoomScreen.Page.PLACES, "the map picture opens the land")
	check(not await click(main, &"map2") and await click(main, &"map1") and Progress.map == Maps.DESERT, "only places reached so far can be chosen")
	await tap(KEY_ESCAPE)
	await tap(KEY_ENTER)
	check(main.sim.map == Maps.DESERT, "and there it goes")
	check(main.sounds.wanted == &"horde" or main.sim.time < 0.2, "and the music starts")
	main._to_lobby()
	check(main.sounds.wanted == &"menu", "the lobby has its own")
	await old_runs(main)
	await watching_friends(main)
	await hiding_friends(main)
	await green_numbers(main)
	await sure_to_leave(main)
	await shopping_in_a_room(main)
	await finding_stones(main)
	for file: String in [Progress.path, Progress.path + ".bak", Progress.past_path(), Progress.past_path() + ".bak", Progress.stones_path(), Progress.stones_path() + ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("%d failed" % failed)
	quit(1 if failed else 0)


## The black knight falls, what he drops is shown once: after a run that was left and after one that ended.
func finding_stones(main: Node) -> void:
	Progress.all_open = false
	Progress.stones = {}
	for left: bool in [true, false]:
		main._to_lobby()
		await create_timer(0.3).timeout
		await tap(KEY_ENTER)
		var s: RunSim = main.sim
		s.time = 200.0
		s.horde.spawn(EnemyTypes.WARLORD, s.players[0].pos + Vector2(4, 0), 1.0)
		s.horde.source = 0
		s.horde.damage(EnemyTypes.WARLORD * Horde.SEG, 5.0, Vector2.ZERO, 0)
		s._collect_deaths()
		await ticks(6)
		var found := s.players[0].finds.size()
		var before := 0
		for n: int in Progress.stones.values():
			before += n
		if left:
			main._break_off()
		else:
			s.phase = RunSim.Phase.WON
			await create_timer(3.2).timeout
		await ticks(3)
		var after := 0
		for n: int in Progress.stones.values():
			after += n
		check(found == 1 and after == before + 1 and main.curtain.waiting() and main.curtain.mode == "stones", "a stone of %s run comes home and is shown (%d found, %d and now %d)" % ["a broken off" if left else "a finished", found, before, after])
		await create_timer(0.5).timeout
		for k in 8:
			if main.curtain.waiting():
				await tap(KEY_ENTER if k % 2 == 0 else KEY_ESCAPE)
				await create_timer(0.5).timeout
		check(not main.curtain.waiting() and main.finds_due.is_empty(), "once")
		main._to_lobby()
		await ticks(3)
		check(not main.curtain.waiting() and after == Progress.stones.values().reduce(func(a: int, b: int) -> int: return a + b, 0), "and not again in the lobby")
	Progress.all_open = true


## The list of old runs, and one of them opened again.
func old_runs(main: Node) -> void:
	var room: RoomScreen = main.room
	var before := Progress.past.size()
	check(before == 3 and Progress.past[0]["end"] == "won", "every finished run is kept, those left at once are not (%d)" % before)
	await click(main, &"main")
	main.sim.time = 200.0
	main._break_off()
	check(Progress.past.size() == before + 1 and Progress.past[0]["end"] == "left" and int(Progress.past[0]["time"]) == 200, "one left after some minutes is kept as such")
	var left := Progress.past[0]
	main.sim.phase = RunSim.Phase.LOST
	Progress.remember(Past.note(main.sim, 0, ["Oyuncu"]))
	check(Progress.past.size() == before + 1 and Progress.past[0]["end"] == "lost" and Progress.past[0]["run"] == left["run"], "if it ends later after all, only the end stays")
	Progress.past = []
	Progress.load_all()
	check(Progress.past.size() == before + 1 and Progress.past[0]["end"] == "lost", "and the next start of the game finds them")
	Progress.all_open = true
	check(await click(main, &"past") and room.page == RoomScreen.Page.HISTORY, "one click in the lobby opens the list")
	check(await click(main, &"past1") and room.page == RoomScreen.Page.PAST and room.report["past"] == Progress.past[1], "another one the results of an old run")
	check(await click(main, &"guard") and room.report["tab"] == &"guard" and not await click(main, &"goals"), "with its tables, without objectives")
	await tap(KEY_R)
	check(main.in_lobby and room.visible, "R starts nothing there")
	await tap(KEY_ESCAPE)
	check(room.page == RoomScreen.Page.HISTORY, "Esc goes back to the list")
	await tap(KEY_ESCAPE)
	check(room.page == RoomScreen.Page.LOBBY and main.in_lobby, "and then to the lobby")


## Leaving the game is asked about first, by the cross in the lobby and by the one of the window.
func sure_to_leave(main: Node) -> void:
	var ask: Ask = main.ask
	check(not ask.visible and await click(main, &"quit"), "the cross in the lobby")
	check(ask.visible and "emin misin" in ask.words and ask.more == "", "asks first")
	await tap(KEY_ESCAPE)
	check(not ask.visible and main.room.page == RoomScreen.Page.LOBBY, "Esc means no")
	await click(main, &"quit")
	await create_timer(0.3).timeout
	check(ask.press(&"no") and not ask.visible, "so does the button")
	main._start()
	main.sim.time = 90.0
	await ticks(3)
	var before := Progress.past.size()
	main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await ticks(3)
	var at: float = main.sim.time
	check(ask.visible and ask.more != "" and main.user_paused, "the cross of the window asks as well, and a run alone waits meanwhile")
	await ticks(20)
	check(main.sim.time == at and Progress.past.size() == before, "nothing is given up before the answer")
	await tap(KEY_ESCAPE)
	check(not ask.visible and main.user_paused, "no leads back to the pause")
	await tap(KEY_ESCAPE)
	check(not main.user_paused, "and on with the run")
	var left := [0]
	ask.ask("?", "", "Evet", func() -> void: left[0] += 1)
	await create_timer(0.3).timeout
	await tap(KEY_ENTER)
	check(left[0] == 1 and not ask.visible, "yes does it, once")
	main._to_lobby()


## Health that comes back stands over the head as a green number.
func green_numbers(main: Node) -> void:
	main._start()
	var sim: RunSim = main.sim
	var hud: Hud = main.hud
	var p := sim.players[0]
	sim.spawn_budget = -1e9
	sim.tides = false
	p.max_hp = 200.0
	p.hp = 20.0
	await ticks(70)
	check(hud.mends.is_empty(), "the usual slow recovery shows nothing")
	p.heal(34.0, &"potion")
	await ticks(3)
	check(hud.mends.size() == 1 and roundi(hud.mends[0]["amount"]) == 34, "a big gift shows at once: +34 (%s)" % [hud.mends])
	await ticks(100)
	check(hud.mends.is_empty(), "and is gone after a while")
	var shown := 0.0
	var times := 0
	var seen := {}
	for k in 180:
		if k % 30 == 0:
			p.heal(3.0, &"ward")
		await ticks(1)
		for m in hud.mends:
			if not seen.has(m["born"]):
				seen[m["born"]] = true
				times += 1
				shown += m["amount"]
	check(times >= 2 and times <= 3 and shown >= 10.0 and shown < 21.0, "holy ground is added up to one number a second (%d, %.1f)" % [times, shown])
	p.hp = p.max_hp
	p.heal(50.0, &"potion")
	await ticks(80)
	check(hud.mends.all(func(m: Dictionary) -> bool: return m["amount"] < 21.0), "nothing came back to whoever was whole")
	sim.time += 60.0
	p.mended += 500.0
	await ticks(3)
	check(hud.mends.is_empty(), "whoever returns into a run does not see all that was healed meanwhile")
	main._to_lobby()


func mouse(button: MouseButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await ticks(2)


## Whoever is down may look through the eyes of a friend who still stands.
func watching_friends(main: Node) -> void:
	main._start()
	var heroes: Array[int] = [Hero.MAGE, Hero.ARCHER, Hero.PRIEST]
	main.sim = RunSim.new(5, heroes)
	var sim: RunSim = main.sim
	sim.spawn_budget = -1e9
	sim.tides = false
	sim.players[1].pos = Vector2(30, 0)
	sim.players[2].pos = Vector2(-30, 10)
	main.commands = [PlayerCommand.new(), PlayerCommand.new(), PlayerCommand.new()] as Array[PlayerCommand]
	main._show_run(["Ben", "Bir", "İki"])
	var view: RunView = main.view
	await ticks(10)
	await mouse(MOUSE_BUTTON_LEFT)
	check(view.eye() == 0, "as long as I stand, a click changes nothing")
	sim.hurt_player(0, 1e6)
	await ticks(3)
	await mouse(MOUSE_BUTTON_LEFT)
	check(not sim.players[0].alive and not main.ended and view.eye() == 0, "the click in which I fall does not turn the camera")
	await create_timer(0.7).timeout
	check(main.hud._gray > 0.9, "my own place is grey")
	await mouse(MOUSE_BUTTON_LEFT)
	await create_timer(1.2).timeout
	var on := view.camera.position - RunView.CAMERA_OFFSET * view.zoom
	check(view.eye() == 1 and Vector2(on.x, on.z).distance_to(sim.players[1].pos) < 0.6, "a click takes the camera to a friend (%s)" % on)
	check(main.hud._gray < 0.1 and main.hud.watching() and not view.aim_mark.visible, "in full colour and without my cursor on the ground")
	await mouse(MOUSE_BUTTON_LEFT)
	check(view.eye() == 2, "the next click to the next one")
	sim.players[1].gone = true
	main.commands[1].gone = true
	await ticks(3)
	await mouse(MOUSE_BUTTON_LEFT)
	check(view.eye() == 2, "never to somebody who has left")
	main.commands[1].gone = false
	await ticks(3)
	sim.hurt_player(2, 1e6)
	await ticks(4)
	check(view.eye() == 1, "if he falls too it goes on to another")
	await mouse(MOUSE_BUTTON_RIGHT)
	check(view.eye() == 0, "the right button brings it back to me")
	await mouse(MOUSE_BUTTON_LEFT)
	check(view.eye() == 1, "and I may look again")
	sim.players[0].returns_in = 0.9
	await ticks(3)
	check(view.eye() == 0 and not sim.players[0].alive, "a moment before I get up it is with me")
	await ticks(60)
	check(sim.players[0].alive and view.watched == -1, "and stays there")
	main.commands = [PlayerCommand.new()] as Array[PlayerCommand]
	main._to_lobby()


## Tab, and a click on a friend's switch or his number: his effects are gone from my screen, and the run does not notice.
func hiding_friends(main: Node) -> void:
	for again: bool in [false, true]:
		main._start()
		var heroes: Array[int] = [Hero.MAGE, Hero.ARCHER, Hero.PRIEST]
		main.sim = RunSim.new(5, heroes)
		var sim: RunSim = main.sim
		sim.spawn_budget = -1e9
		sim.tides = false
		main.commands = [PlayerCommand.new(), PlayerCommand.new(), PlayerCommand.new()] as Array[PlayerCommand]
		main._show_run(["Ben", "Bir", "İki"])
		var view: RunView = main.view
		await ticks(3)
		if again:
			check(view.sides.hides(1) and not view.sides.hides(2), "the next run with the same friend and hero starts as I left it")
			await hold_tab(main, func() -> void: await tap(KEY_1))
			check(not view.sides.hides(1), "and his number brings them back")
			main.commands = [PlayerCommand.new()] as Array[PlayerCommand]
			main._to_lobby()
			return
		main.tip.pointed = BuildPanel.switch_box(main.hud.size, 1).get_center()
		await mouse(MOUSE_BUTTON_LEFT)
		check(not view.sides.hides(2), "without Tab a click there means nothing")
		await hold_tab(main, func() -> void: await mouse(MOUSE_BUTTON_LEFT))
		check(view.sides.hides(2) and not view.sides.hides(1), "Tab and a click on the second friend's switch hide his effects")
		await hold_tab(main, func() -> void: await mouse(MOUSE_BUTTON_LEFT))
		check(not view.sides.hides(2), "another click shows them again")
		main.tip.pointed = main.hud.size * 0.5
		await hold_tab(main, func() -> void: await mouse(MOUSE_BUTTON_LEFT))
		check(not view.sides.hides(1) and not view.sides.hides(2), "a click beside the switches changes nothing")
		main.tip.pointed = Vector2(-1, -1)
		await tap(KEY_1)
		check(not view.sides.hides(1), "nor does a number without Tab")
		await hold_tab(main, func() -> void: await tap(KEY_1))
		check(view.sides.hides(1) and not view.sides.hides(2) and not view.sides.hides(0) and not view.sides.hides(RunSim.FOE), "Tab and 1 hide the first friend, and nobody else")
		await hold_tab(main, func() -> void: await tap(KEY_3))
		check(view.sides.hides(1) and not view.sides.hides(2), "a number nobody has does nothing")
		sim.hurt_player(0, 1e6)
		view.watched = 1
		await ticks(2)
		check(view.eye() != 1 or not view.sides.hides(1), "through his own eyes I see his effects all the same")
		main.commands = [PlayerCommand.new()] as Array[PlayerCommand]
		main._to_lobby()
		await ticks(2)


func hold_tab(main: Node, what: Callable) -> void:
	key(KEY_TAB, true)
	await ticks(2)
	for k in 30:                            # with many programs at once a frame can come late
		if not main.hud.details:
			await ticks(1)
	check(main.hud.details, "Tab is held")
	await what.call()
	key(KEY_TAB, false)
	await ticks(2)


## The complaint of 0.10.1: whoever wanted to spend gold had to close the room and send a new code.
func shopping_in_a_room(main: Node) -> void:
	var room: RoomScreen = main.room
	main.args["norouter"] = "1"
	main.beacon.only_here = true
	check(await click(main, &"open") and main.mode == main.Mode.HOST and room.open and not room.codes.is_empty(), "one switch opens the room to friends")
	var secret: int = main.host.secret
	Progress.gold = 1000
	Progress.perks = Perks.clean([])
	check(await click(main, &"smith") and room.page == RoomScreen.Page.SMITH, "the blacksmith opens over it")
	check(await click(main, &"perk0") and Progress.perks[0] == 1 and Progress.gold < 1000, "a click buys an upgrade")
	check(main.host != null and main.host.secret == secret and main.host.slots[0]["perks"][0] == 1, "the room is the same, code and all, and knows about it")
	await tap(KEY_ESCAPE)
	await tap(KEY_ENTER)
	check(not main.in_lobby and is_equal_approx(main.sim.players[0].might, 1.03), "and the next run has it (%.2f)" % main.sim.players[0].might)
	await tap(KEY_ESCAPE)
	var t: float = main.sim.time
	await ticks(20)
	check(main.sim.time == t, "alone in an open room Esc still stops the game")
	await tap(KEY_ESCAPE)
	main.sim.hurt_player(0, 1e6)
	await create_timer(2.4).timeout
	check(main.ended and room.page == RoomScreen.Page.REPORT and not main.host.running, "the run ends, the room stays")
	main.me().gold = 0.0
	check(await click(main, &"main") and main.in_lobby and main.host.secret == secret and main.link.hosting, "back in the same lobby")
	check(await click(main, &"open") and main.mode == main.Mode.SOLO and not main.link.hosting, "the switch closes it again")
