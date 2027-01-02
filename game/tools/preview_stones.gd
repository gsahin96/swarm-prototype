extends SceneTree
## What the stones look like in a crowd, moment by moment, one row for each, as the game's own camera sees it; and how new ones fall.
## Needs a window: godot --path . --windowed --resolution 1280x900 --script res://tools/preview_stones.gd -- <folder> [hero=mage] [part=r] [map=0] [zoom=0.5] [near] [friend] [light] [foes=46] [ruby opal ...]
## `fall`: a black knight leaves a stone for three people; `king`: three for each of them at once; `throne`: a real king dies at his
## place, on the hardest level; `crowd`: five people with six stones each late in a run. Without names: all twenty.
## `light` is how it looks with the small picture of the lobby's switch (Progress.rich off).
## `near` shows the middle of the picture, as big as it is on a screen of 1920 x 1080.
## Several names with + between them go into one ability: ruby+jade+pearl

const AGES: Array[float] = [0.07, 0.2, 0.4, 0.7, 1.3]
const DROPS: Array[float] = [0.1, 0.35, 0.6, 1.0, 1.5, 1.9, 2.1, 2.35, 2.6, 2.95]
const CELL := Vector2i(384, 270)
const ROWS := 5                      ## to a picture

var map := 0
var foes := 46
var zoom := 0.5
var friend := false
var near := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var hero := Hero.MAGE
	var part := Stones.R
	var names: Array[String] = []
	for a in args.slice(1):
		if a.begins_with("map="):
			map = int(a.trim_prefix("map="))
		elif a.begins_with("hero="):
			hero = CharacterRig.HEROES.find(a.trim_prefix("hero="))
		elif a.begins_with("part="):
			part = Stones.E if a == "part=e" else Stones.R
		elif a.begins_with("foes="):
			foes = int(a.trim_prefix("foes="))
		elif a.begins_with("zoom="):
			zoom = float(a.trim_prefix("zoom="))
		elif a == "friend":
			friend = true
		elif a == "light":
			Progress.rich = false
		elif a == "near":
			near = true
		else:
			names.append(a)
	if names.is_empty():
		for id in Stones.KEYS:
			names.append(str(id))
	await process_frame
	var falls := names.filter(func(n: String) -> bool: return n in ["fall", "king", "throne", "crowd"])
	for what: String in falls:
		names.erase(what)
		if what == "throne":
			await _throne(hero, "%s/stones_throne.png" % args[0])
		elif what == "crowd":
			await _crowd(hero, "%s/stones_crowd.png" % args[0])
		else:
			await _fall(what == "king", hero, "%s/stones_%s.png" % [args[0], what])
	for from in range(0, names.size(), ROWS):
		var some := names.slice(from, from + ROWS)
		var sheet := Image.create(CELL.x * AGES.size(), CELL.y * some.size(), false, Image.FORMAT_RGB8)
		for row in some.size():
			await _strip(hero, part, some[row].split("+"), sheet, row)
		sheet.save_png("%s/stones_%s_%s_%s.png" % [args[0], CharacterRig.HEROES[hero], "e" if part == Stones.E else "r", some[0]])
		print("rows: ", some)
	quit()


func _scene(heroes: Array[int]) -> RunView:
	var sim := RunSim.new(5, heroes, [], 2, map)
	sim.horde.terrain.rocks.clear()
	sim.horde.terrain.cells.fill(-1)
	var view := RunView.new(sim)
	root.add_child(view)
	for slot in sim.players.size():
		var p := sim.players[slot]
		p.pos = Vector2(-9, 9) + [Vector2.ZERO, Vector2(4.5, -2.0), Vector2(-4.5, -1.5)][slot]
		p.level = PlayerState.ULT_LEVEL
		p.max_hp = 1e5
		p.hp = 7e4
	return view


## The first one uses his ability, or with `friend` somebody next to him does, as he sees it.
func _strip(hero: int, part: int, ids: PackedStringArray, sheet: Image, row: int) -> void:
	var people: Array[int] = [hero]
	if friend:
		people = [Hero.ARCHER, hero]
	var view := _scene(people)
	view.zoom = zoom if not near else root.get_texture().get_height() / 1080.0
	var sim := view.sim
	var p := sim.players[people.size() - 1]
	for n in ids.size():
		p.sockets[(part - 1) * Stones.SLOTS + n] = StringName(ids[n])
		p.tiers[(part - 1) * Stones.SLOTS + n] = 2
	for k in foes:
		var at := p.pos + Vector2.from_angle(k * 2.4) * (2.2 + 0.95 * sqrt(k))
		var i := sim.horde.spawn([EnemyTypes.GRUNT, EnemyTypes.RUNNER, EnemyTypes.GRUNT, EnemyTypes.BRUTE][k % 4], at, 1e6)
		if k % 5 == 0 and ids.has("amber"):
			sim.horde.hp[i] = 1.0
	await _watch(view, func(age: float) -> void:
		var all: Array[PlayerCommand] = []
		for one in sim.players:
			one.bolt_wait = 1e6
			var c := PlayerCommand.new()
			c.auto_aim = false
			c.aim = one.pos + Vector2(6, 1)
			if one == p:
				c.cast = part == Stones.E and absf(age) < 0.009
				c.ultimate = part == Stones.R and absf(age) < 0.009
			all.append(c)
		_tick(view, all), AGES, sheet, row, AGES.size())
	view.free()


## Stones for everybody out of a giant who has just fallen near the first one.
func _fall(king: bool, hero: int, path: String) -> void:
	var view := _scene([hero, Hero.WARRIOR, Hero.BARD])
	view.zoom = zoom
	var sim := view.sim
	var at := sim.players[0].pos + Vector2(3.0, -3.5)
	sim.horde.spawn(EnemyTypes.BRUTE if king else EnemyTypes.WARLORD, at, 1e6)
	for k in foes:
		sim.horde.spawn([EnemyTypes.GRUNT, EnemyTypes.RUNNER][k % 2], at + Vector2.from_angle(k * 2.4) * (4.0 + 0.95 * sqrt(k)), 1e6)
	var sheet := Image.create(CELL.x * 5, CELL.y * 2, false, Image.FORMAT_RGB8)
	await _watch(view, func(age: float) -> void:
		var all: Array[PlayerCommand] = []
		for one in sim.players:
			one.bolt_wait = 1e6
			all.append(PlayerCommand.new())
		_tick(view, all, func() -> void:
			if absf(age) < 0.009:
				if king:
					sim.news.append(&"boss_dead")
				else:
					sim.horde.deaths.append_array([at.x, at.y, EnemyTypes.WARLORD, 0])
				sim.drop_stones(at, Stones.KING[2] if king else Stones.KNIGHT)), DROPS, sheet, 0, 5)
	sheet.save_png(path)
	view.free()


## The last moments of a run, up to the picture of victory.
func _throne(hero: int, path: String) -> void:
	var sim := RunSim.new(7, [hero, Hero.WARRIOR, Hero.BARD], [], 2, map)
	sim.time = Waves.RUN_SECONDS - 0.5
	var view := RunView.new(sim)
	root.add_child(view)
	view.zoom = zoom
	var all: Array[PlayerCommand] = [PlayerCommand.new(), PlayerCommand.new(), PlayerCommand.new()]
	while sim.boss == null or sim.time < sim.boss.born + Boss.INTRO + 0.2:
		for p in sim.players:
			p.hp = p.max_hp
		_tick(view, all)
	sim.boss.stage = Boss.PHASES - 1
	for k in 600:
		if sim.victory_at < INF:
			break
		sim.horde.hp[Boss.INDEX] = 1.0
		for slot in 3:
			sim.players[slot].pos = sim.boss.here(sim) + Vector2(slot * 2.0 - 1.0, 4.0)
		_tick(view, all)
	var fell := sim.stones_fell.size()
	var sheet := Image.create(CELL.x * 5, CELL.y * 2, false, Image.FORMAT_RGB8)
	await _watch(view, func(_age: float) -> void: _tick(view, all), DROPS, sheet, 0, 5, 0.0)
	print("stones: %d, still to come: %d, seconds to the end: %.2f" % [fell, view.stones.falling.size(), sim.victory_at - sim.time])
	sheet.save_png(path)
	view.free()


## Is it still possible to see what is going on when everybody has all his stones?
func _crowd(hero: int, path: String) -> void:
	var sim := RunSim.new(11, [hero, Hero.WARRIOR, Hero.PRIEST, Hero.ARCHER, Hero.DRUID], [], 1, map)
	sim.time = 420.0
	var bots: Array[Bot] = []
	for slot in sim.players.size():
		var p := sim.players[slot]
		bots.append(Bot.new(slot + 1, 2.0))
		p.level = 20
		p.max_hp = 1e5
		p.hp = 7e4
		for id: StringName in [&"axes", &"lightning", &"frost"]:
			p.ranks[id] = 4
		for k in p.sockets.size():
			p.sockets[k] = Stones.KEYS[(slot * p.sockets.size() + k) % Stones.KEYS.size()]
			p.tiers[k] = 2
	var view := RunView.new(sim)
	root.add_child(view)
	view.zoom = zoom
	var sheet := Image.create(CELL.x * 5, CELL.y * 2, false, Image.FORMAT_RGB8)
	var ages: Array[float] = []
	for k in 10:
		ages.append(14.0 + k * 0.7)
	await _watch(view, func(_age: float) -> void:
		var all: Array[PlayerCommand] = []
		for slot in sim.players.size():
			all.append(bots[slot].decide(sim, slot))
			sim.players[slot].xp = 0
			sim.players[slot].ult_wait = minf(sim.players[slot].ult_wait, 5.0)
		sim.tick(all)
		view.after_tick()
		view.render(1.0, RunSim.TICK), ages, sheet, 0, 5, 0.0)
	print("creatures: ", sim.horde.alive)
	sheet.save_png(path)
	view.free()


## `between` happens after the rules have run and before anybody looks.
func _tick(view: RunView, all: Array[PlayerCommand], between := Callable()) -> void:
	var sim := view.sim
	sim.spawn_budget = -1e9
	sim.tides = false
	sim.next_elite = INF
	sim.next_quest = 99
	sim.next_formation = 99
	sim.guide = Vector2(40, 40)
	sim.guide_was = sim.guide
	for p in sim.players:
		p.xp = 0
	sim.tick(all)
	if between.is_valid():
		between.call()
	view.after_tick()
	view.render(1.0, RunSim.TICK)


func _watch(view: RunView, step: Callable, ages: Array[float], sheet: Image, row: int, wide: int, age := -0.5) -> void:
	for shot in ages.size():
		while age < ages[shot]:
			step.call(age)
			age += RunSim.TICK
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		if near:
			img = img.get_region(Rect2i((img.get_size() - CELL) / 2, CELL))
		else:
			img.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(shot % wide * CELL.x, (row + shot / wide) * CELL.y))
