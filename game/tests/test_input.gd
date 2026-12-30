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
	var main: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await ticks(20)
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
	check(p.ranks.size() == 1 and not main.overlay.visible, "key 2 picks a card and closes them")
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
	print("%d failed" % failed)
	quit(1 if failed else 0)
