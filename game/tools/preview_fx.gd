extends SceneTree
## A strip of pictures for every effect, from its birth to its end, as the game's own camera sees it. Needs a window:
## godot --path . --windowed --resolution 1280x960 --script res://tools/preview_fx.gd -- <folder> [map=0] [case ...]

const AGES: Array[float] = [0.02, 0.08, 0.16, 0.28, 0.45, 0.7, 1.1]
const CELL := Vector2i(400, 330)
const SPOT := Vector2(4.5, 0.0)            ## where it happens, beside the hero

var sim: RunSim
var view: RunView
var font: Font


func _cases() -> Dictionary:
	var out := {}
	for made: Array in [[&"fire", 3.0], [&"fire", 5.0], [&"quake", 3.6], [&"holy", 4.5], [&"shadow", 3.2], [&"winter", 4.5], [&"frost", 3.0], [&"spirit", 2.4], [&"thorns", 3.2], [&"sun", 1.7], [&"claw", 1.5], [&"dragon", 7.0]]:
		out["%s%d" % [made[0], roundi(made[1])]] = func() -> void: sim.bursts.append({"at": sim.players[0].pos + SPOT, "radius": made[1], "kind": made[0], "by": 0})
	out["king"] = func() -> void: sim.bursts.append({"at": sim.players[0].pos + SPOT, "radius": 4.5, "kind": &"fire", "by": RunSim.FOE})
	out["meteor"] = func() -> void: sim.impacts.append({"at": sim.players[0].pos + SPOT, "radius": 3.8, "by": 0})
	out["pops"] = func() -> void:
		for i in 14:
			var at := sim.players[0].pos + SPOT + Vector2((i % 5 - 2) * 1.6, (i / 5 - 1) * 1.8)
			sim.bolts.pops.append_array([at.x, at.y, 0.7, float(i), 0.0])
	out["pops_evolved"] = func() -> void:
		for i in 14:
			var at := sim.players[0].pos + SPOT + Vector2((i % 5 - 2) * 1.9, (i / 5 - 1) * 2.2)
			sim.bolts.pops.append_array([at.x, at.y, 1.5, 20.0 + i, 0.0])
	out["zaps"] = func() -> void:
		sim.zaps.append({"from": Vector2.INF, "at": sim.players[0].pos + SPOT, "evolved": false, "by": 0})
		sim.zaps.append({"from": sim.players[0].pos, "at": sim.players[0].pos + Vector2(2.0, 3.0), "evolved": false, "by": 0})
		sim.zaps.append({"from": sim.players[0].pos + Vector2(2.0, 3.0), "at": sim.players[0].pos + Vector2(6.0, 3.5), "evolved": true, "by": 0})
	out["nova"] = func() -> void: sim.novas.append({"at": sim.players[0].pos + SPOT, "radius": 7.0, "seconds": 3.0, "by": 0})
	out["pillar"] = func() -> void: view.gear.pillar(sim.players[0].pos + SPOT, 2.4, Color(1.0, 0.8, 0.3), 1.6)
	out["slash"] = func() -> void: sim.swings.append({"slot": 0, "arc": 190.0, "reach": 4.0, "raging": false, "evolved": false})
	out["slash_rage"] = func() -> void: sim.swings.append({"slot": 0, "arc": 360.0, "reach": 4.6, "raging": true, "evolved": true})
	for kind: StringName in [&"poison", &"fire", &"ward", &"shadow", &"trail", &"vines"]:
		out["zone_%s" % kind] = func() -> void:
			sim.last_id += 1
			sim.zones.append({"id": sim.last_id, "kind": kind, "at": sim.players[0].pos + SPOT, "radius": 3.4, "damage": 0.0, "every": 9.0, "next": sim.time + 9.0, "born": sim.time, "until": sim.time + 1.3, "by": 0, "source": &"flask", "evolved": false, "heal": 0.0})
	out["breath"] = func() -> void:
		sim.players[0].ranks[&"breath"] = 3
		sim.players[0].breath_until = sim.time + 1.0
	return out


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var map := 0
	var wanted: Array[String] = []
	for a in args.slice(1):
		if a.begins_with("map="):
			map = int(a.trim_prefix("map="))
		else:
			wanted.append(a)
	await process_frame
	font = Look.bold()
	sim = RunSim.new(5, [Hero.MAGE], [], 0, map)
	sim.guide = Vector2(40, 40)
	view = RunView.new(sim)
	root.add_child(view)
	view.zoom = 0.72
	sim.horde.terrain.rocks.clear()
	sim.horde.terrain.cells.fill(-1)
	sim.players[0].pos = Vector2(-9, 9)
	sim.players[0].prev_pos = sim.players[0].pos
	for k in 120:
		_tick(Callable())
	var all := _cases()
	for called: String in all:
		if not wanted.is_empty() and not wanted.any(func(w: String) -> bool: return called.begins_with(w)):
			continue
		var strip := Image.create(CELL.x * AGES.size(), CELL.y, false, Image.FORMAT_RGB8)
		_tick(all[called])
		var age := 0.0
		for i in AGES.size():
			while age + 0.001 < AGES[i]:
				_tick(Callable())
				age += RunSim.TICK
			await process_frame
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			var mid := Vector2i(view.camera.unproject_position(Vector3(sim.players[0].pos.x + 2.6, 0.8, sim.players[0].pos.y)))
			var wide := Vector2i(CELL.x * 2, CELL.y * 2)
			var part := shot.get_region(Rect2i((mid - wide / 2).clamp(Vector2i.ZERO, shot.get_size() - wide), wide))
			part.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
			strip.blit_rect(part, Rect2i(Vector2i.ZERO, CELL), Vector2i(i * CELL.x, 0))
		strip.save_png("%s/%s.png" % [folder, called])
		for k in 100:
			_tick(Callable())
	quit()


## One step of the rules with nobody in the way, plus whatever the case wants to have happened in it.
func _tick(happen: Callable) -> void:
	var p := sim.players[0]
	p.hp = p.max_hp
	sim.guide = Vector2(40, 40)
	sim.guide_was = sim.guide
	p.bolt_wait = 1e6
	p.xp = 0
	var c := PlayerCommand.new()
	c.aim = p.pos + Vector2(5, 0)
	sim.spawn_budget = -1e6
	sim.tides = false
	sim.tick([c])
	if happen.is_valid():
		happen.call()
	view.after_tick()
	view.render(1.0, RunSim.TICK)
