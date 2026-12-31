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


func _initialize() -> void:
	Progress.path = "user://test_progress_input.cfg"      # the rule tests run at the same time
	var main: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await ticks(20)
	Progress.all_open = true            # after the game has started; the locks have their own check below
	check(main.room.page == RoomScreen.Page.MENU and main.sim.time == 0.0, "the game opens with the main menu and waits")
	await create_timer(0.4).timeout
	await tap(KEY_3)
	check(main.room.page == RoomScreen.Page.JOIN, "key 3 asks for a room code")
	main._join("not a code")
	await ticks(3)
	check(main.room.page == RoomScreen.Page.MENU, "a wrong code leads back to the menu")
	await tap(KEY_1)
	check(main.choosing_hero and main.overlay.visible and not main.room.visible, "key 1 leads to the class screen")
	await create_timer(0.4).timeout
	await tap(KEY_1)
	check(not main.choosing_hero and main.sim.players[0].hero == Hero.MAGE, "key 1 starts a run with the mage")
	var p: PlayerState = main.sim.players[0]
	var at := p.pos
	key(KEY_W, true)
	key(KEY_D, true)
	await ticks(30)
	key(KEY_W, false)
	key(KEY_D, false)
	check(p.pos.x > at.x + 1.0 and p.pos.y < at.y - 1.0, "W and D run up and right")
	var speed := (p.pos - at).length() / (30 * RunSim.TICK)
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
	main.sim.hurt_player(0, 1e6)
	await ticks(5)
	check(main.ended and main.overlay.visible, "dying shows the end screen")
	await tap(KEY_R)
	check(not main.ended and main.sim.time < 1.0 and main.sim.players[0].alive, "R starts a new run")
	var change: Button = null
	main.sim.hurt_player(0, 1e6)
	await ticks(5)
	for b: Button in main.overlay.find_children("*", "Button", true, false):
		if b.text == "Kahraman değiştir":
			change = b
	check(change != null, "the end screen offers another class")
	change.pressed.emit()
	await create_timer(0.4).timeout
	await tap(KEY_R)
	check(main.choosing_hero, "R does not skip the class screen")
	await tap(KEY_2)
	p = main.sim.players[0]
	check(p.hero == Hero.ARCHER and not main.overlay.visible, "key 2 starts a run with the archer")
	at = p.pos
	await tap(KEY_E)
	await ticks(15)
	check(p.skill_wait > 0.0 and p.pos.distance_to(at) > 4.0, "E makes the archer leap")
	p.level = PlayerState.ULT_LEVEL
	await tap(KEY_R)
	check(main.sim.rains.size() == 1, "R starts the rain of arrows")
	main._choose_hero()
	await create_timer(0.4).timeout
	await tap(KEY_3)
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
	await ticks(5)
	var words := ""
	for l: Label in main.overlay.find_children("*", "Label", true, false):
		words += l.text
	check(main.ended and "Zafer" in words, "beating the boss shows the victory screen")
	Progress.all_open = false
	Progress.deeds = []
	main._choose_hero()
	await create_timer(0.4).timeout
	await tap(KEY_7)
	check(main.choosing_hero, "a locked hero cannot be chosen")
	Progress.deeds = ["win2"]
	await tap(KEY_7)
	check(not main.choosing_hero and main.sim.players[0].hero == Hero.NECROMANCER, "once opened he can")
	Progress.all_open = true
	for more: Array in [[KEY_4, Hero.PRIEST, "priest"], [KEY_5, Hero.ROGUE, "rogue"], [KEY_6, Hero.BARBARIAN, "barbarian"], [KEY_8, Hero.SHAMAN, "shaman"], [KEY_9, Hero.DRUID, "druid"]]:
		main._choose_hero()
		await create_timer(0.4).timeout
		await tap(more[0])
		check(main.sim.players[0].hero == more[1] and not main.overlay.visible, "a number key starts a run with the %s" % more[2])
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
	var cards: Array = p.offers.duplicate()
	await tap(KEY_4)
	check(p.rerolls == 0 and p.offers != cards and p.offers.size() == 3 and main.overlay.visible, "key 4 rolls the dice for other cards")
	await create_timer(0.4).timeout
	await tap(KEY_1)
	check(not main.overlay.visible, "and then one is taken")
	main.me().gold = 40.0
	var purse: int = Progress.gold
	main._to_menu()
	check(Progress.gold == purse + 40, "leaving a run halfway keeps its gold")
	Progress.maps = 1
	main._choose_hero()
	var places: Array = main.overlay.find_children("*", "Button", true, false)
	check(not places[1].disabled and places[2].disabled, "only places reached so far can be chosen")
	places[1].pressed.emit()
	await create_timer(0.4).timeout
	await tap(KEY_1)
	check(main.sim.map == Maps.DESERT and Progress.map == Maps.DESERT, "a click on the second leads there")
	check(main.sounds.wanted == &"horde" or main.sim.time < 0.2, "and the music starts")
	main._to_menu()
	check(main.sounds.wanted == &"menu", "the menu has its own")
	await create_timer(0.4).timeout
	await tap(KEY_4)
	check(main.room.page == RoomScreen.Page.SMITH, "key 4 leads to the blacksmith")
	Progress.gold = 1000
	main.room.show_smith()
	var before: int = Progress.perks[0]
	(main.room.find_children("*", "Button", true, false)[0] as Button).pressed.emit()
	check(Progress.perks[0] == before + 1 and Progress.gold < 1000, "a click buys an upgrade")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.path))
	print("%d failed" % failed)
	quit(1 if failed else 0)
