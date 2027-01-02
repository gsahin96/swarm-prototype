extends SceneTree
## Does what you see match the rules? godot --headless --path . --script res://tests/test_motion.gd

const STEP := 1.0 / 60.0

var failed := 0
var checks := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("FAIL  ", what)


func _initialize() -> void:
	archer_cycle()
	warrior_blow()
	heavy_blows()
	every_body_has_its_weight()
	a_blow_stands_still()
	nobody_reckons_with_it()
	mage_meteor()
	monsters_stay_where_they_are()
	monsters_can_be_drawn()
	monsters_fly_as_the_rules_say()
	red_is_for_enemies()
	everything_has_an_owner()
	every_burst_has_a_tone()
	await the_picture_only_reads()
	for hero in Hero.COUNT:
		sane_poses(hero)
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


## The same run with and without somebody looking: drawing must not change the rules. Packed arrays are handed over as they
## are, so a picture that marks something in one marks it in the run.
func the_picture_only_reads() -> void:
	var runs: Array[RunSim] = []
	var bots: Array[Bot] = []
	for n in 2:
		var heroes: Array[int] = [Hero.MAGE, Hero.ARCHER, Hero.PALADIN]
		var sim := RunSim.new(11, heroes)
		sim.time = 300.0
		for p in sim.players:
			p.max_hp = 1e6
			p.hp = 1e6
			for id: StringName in [&"axes", &"lightning", &"keg", &"crescent", &"hammer"]:
				p.ranks[id] = Arsenal.EVOLVED
			# Nearly all stones are somewhere among the three of them, and R comes often.
			p.level = PlayerState.ULT_LEVEL
			for k in p.sockets.size():
				p.sockets[k] = Stones.KEYS[(sim.players.find(p) * p.sockets.size() + k) % Stones.KEYS.size()]
				p.tiers[k] = 2
		runs.append(sim)
	for slot in 3:
		bots.append(Bot.new(slot + 1, 2.0))
	var view := RunView.new(runs[0])
	root.add_child(view)
	await process_frame
	red_missiles(view)
	view.sides.recall(["a", "b", "c"], runs[0].players)
	var same := true
	var hidden := 0
	var seen := 0
	var shards := 0
	var moments := [0, 0]
	for k in 60 * 12:
		var c: Array[PlayerCommand] = []
		for slot in 3:
			c.append(bots[slot].decide(runs[1], slot))
		for s in runs:
			for p in s.players:
				p.ult_wait = minf(p.ult_wait, 2.0)
			s.tick(c)
			if k == 60 * 3:                       # a king's worth of them for everybody
				s.drop_stones(s.players[0].pos + Vector2(3, 0), Stones.KING[2])
		if k == 60 * 6:                           # from here on I do not want to see what the second one does
			view.sides.turn(1)
		view.after_tick()
		var drawn := view.missiles[0].buffer
		moments[0] = maxi(moments[0], view.stones.falling.size())
		moments[1] += runs[0].gleams.size()
		for i in runs[0].bolts.count:
			if runs[0].bolts.by[i] == 1:
				hidden += int(drawn[i * 16 + 15] < 0.0)
				seen += int(drawn[i * 16 + 15] >= 0.0 and k >= 60 * 6)
			elif drawn[i * 16 + 15] < 0.0:
				seen += 1000000
			if runs[0].bolts.by[i] == 0 and runs[0].bolts.from[i] == Arsenal.index(&"flint"):
				shards += 1 if int(drawn[i * 16 + 15]) == StoneView.FLINT else -1000000
		if k % 3 == 0:
			view.render(1.0, 0.05)
		if k % 60 == 59:
			same = same and Snapshot.fingerprint(runs[0]) == Snapshot.fingerprint(runs[1])
	check(same and runs[0].horde.alive > 20, "looking changes nothing in the run (%d creatures)" % runs[0].horde.alive)
	check(hidden > 20 and seen == 0, "a friend whose effects I turned off shoots, but not on my screen, and only he (%d hidden, %d not)" % [hidden, seen])
	check(shards > 20, "what flies off a flint is grey, not an exile's green splinter (%d)" % shards)
	check(moments[1] > 5 and moments[0] >= Stones.KING[2] and view.stones.falling.is_empty(), "stones help (%d times), fall and are gone again (%d)" % [moments[1], moments[0]])
	check(runs[0].horde.hits == runs[1].horde.hits and runs[0].bolts.buffer == runs[1].bolts.buffer, "nor in what it hands over to be drawn")
	view.queue_free()
	await process_frame


## Who hurts whom is told by colour, so red is the enemies' alone (view/sides.gd): the tones of every burst, the missiles, the
## glow of the heroes, the places to stand in, and whatever colour stands in the shaders that draw our side.
func red_is_for_enemies() -> void:
	var list := RegEx.create_from_string("vec3\\(([0-9.]+), ([0-9.]+), ([0-9.]+)\\)")
	var tones := FileAccess.get_file_as_string("res://view/shaders/tones.gdshaderinc")
	for called: String in ["HOT", "MID"]:
		var all := list.search_all(tones.get_slice("vec3 %s[12]" % called, 1).get_slice(";", 0))
		check(all.size() == 12, "%s has a colour for every tone" % called)
		for n in all.size():
			_side(_shown(all[n]), n == Blasts.FOE, "%s %d" % [called, n])
	for n in Effects.TONES.size():
		_side(Effects.TONES[n], n == Blasts.FOE, "the light of tone %d" % n)
	check(not GearView.BURST_KIND.values().has(float(Blasts.FOE)), "no burst of ours has the enemies' tone")
	check(not Effects.POPS.any(func(two: Array) -> bool: return two.has(float(Blasts.FOE))), "nor a hit of ours")
	for hero in Hero.COUNT:
		for strong: bool in [false, true]:
			_side(HeroInfo.glow(hero, strong), false, "the glow of %s" % HeroInfo.LIST[hero]["name"])
	for c: Color in QuestView.TINTS + [RainView.GREEN, RainView.GOLDEN]:
		_side(c, false, "a circle of ours")
	_side(Sides.FOE, true, "the enemies' circles")
	for stuff in BossView.STUFF:
		_side(stuff[2], true, "what glows at the foot of a king's spikes")
	for id in Stones.KEYS:
		_side(StoneView.light_of(id), false, "the light of a %s" % id)
	for file: String in ["mote", "stonering", "jade", "sheen", "stone", "zone", "wave", "arrow", "rain_arrow", "held_arrow", "flame_cone", "zap", "echo", "jingle", "dome", "slash", "guard", "pillar", "frost", "missile", "wings", "foot_ring", "strand", "tentacle", "lightwall", "peal"]:
		for found in list.search_all(FileAccess.get_file_as_string("res://view/shaders/%s.gdshader" % file)):
			if float(found.get_string(1)) <= 3.0:
				_side(_shown(found), false, "%s: %s" % [file, found.get_string()])


## Whatever the rules hand over to be drawn says whose doing it was: without it an enemy's blow would not be red, and a friend's
## could not be hidden.
func everything_has_an_owner() -> void:
	var event := RegEx.create_from_string("(bursts|gleams|zaps|impacts|warnings|novas|leaps|roars|miracles|warnings_bell|cracked|thorns|threads|slams|peals)\\.append\\(")
	var found := 0
	for file in DirAccess.get_files_at("res://sim"):
		if file.get_extension() != "gd":
			continue
		for line in FileAccess.get_file_as_string("res://sim/" + file).split("\n"):
			if event.search(line):
				found += 1
				check("\"by\": " in line, "%s: %s names its owner" % [file, line.strip_edges().left(90)])
	check(found > 40, "%d places where something happens" % found)


## A burst the picture knows nothing of would be drawn as an ordinary blow.
func every_burst_has_a_tone() -> void:
	var name := RegEx.create_from_string("&\"([a-z_]+)\"")
	var kinds := {}
	for file in DirAccess.get_files_at("res://sim"):
		if file.get_extension() != "gd":
			continue
		for line in FileAccess.get_file_as_string("res://sim/" + file).split("\n"):
			if "bursts.append(" in line:
				for found in name.search_all(line.get_slice("\"kind\":", 1).get_slice("\"by\":", 0)):
					kinds[StringName(found.get_string(1))] = line.strip_edges().left(90)
	for kind: StringName in kinds:
		check(kind == &"foe" or GearView.BURST_KIND.has(kind), "the burst %s has a tone: %s" % [kind, kinds[kind]])
	check(kinds.size() > 20 and kinds.has(&"ruby"), "%d kinds of bursts" % kinds.size())


func red_missiles(view: RunView) -> void:
	for mm in view.missiles:
		var mat: ShaderMaterial = mm.get_meta("material")
		for what: String in ["dark", "light", "dark_special", "dark_evolved", "light_evolved"]:
			var c: Variant = mat.get_shader_parameter(what)
			if c is Color:
				_side(c, false, "missile %s, %s" % [mat.get_shader_parameter("kind"), what])


## Shaders count in linear light; brighter than white only means that it glows.
func _shown(found: RegExMatch) -> Color:
	var c := Color(float(found.get_string(1)), float(found.get_string(2)), float(found.get_string(3)))
	var most := maxf(maxf(c.r, c.g), maxf(c.b, 1.0))
	return Color(c.r / most, c.g / most, c.b / most).linear_to_srgb()


func _side(c: Color, enemy: bool, what: String) -> void:
	check(Sides.is_red(c) if enemy else Sides.is_ours(c), "%s is %s (%s, hue %.2f, saturation %.2f)" % [what, "red" if enemy else "anything but red", c.to_html(false), c.h, c.s])


func start(hero: int) -> Array:
	var sim := RunSim.new(3, [hero])
	sim.next_elite = INF
	sim.loot.items.clear()
	sim.loot.next_crate = INF
	return [sim, HeroMotion.of(hero)]


## Runs game and motion together; `watch` sees every frame and whether a shot left in it.
func play(sim: RunSim, m: HeroMotion, c: PlayerCommand, seconds: float, watch: Callable) -> void:
	var list: Array[PlayerCommand] = [c]
	for k in int(seconds / STEP):
		sim.players[0].hp = sim.players[0].max_hp
		var before := m.shots
		sim.tick(list)
		if sim.phase == RunSim.Phase.CHOOSING:
			sim.choose(0, 0)
		m.after_tick(sim.players[0])
		watch.call(m.shots > before)
		m.update(sim.players[0], sim.players[0].facing, true, STEP)


func archer_cycle() -> void:
	var s := start(Hero.ARCHER)
	var m: ArcherMotion = s[1]
	var c := PlayerCommand.new()
	c.auto_aim = false
	c.aim = Vector2(0, 20)
	var drawn := []
	var reached := [9.0]
	var gripped := [true]
	play(s[0], m, c, 6.0, func(shot: bool) -> void:
		if shot and m.shots > 1:
			drawn.append(m.holding and m.string_pull == 1.0 and m.cycle > 0.9)
		var mouth: Vector3 = m.bone_place(2) + m.pose[2] * ArcherMotion.QUIVER
		reached[0] = minf(reached[0], m.bone_place(12).distance_to(mouth))
		if m.cycle < ArcherMotion.REACH and m.holding:
			gripped[0] = false)
	check(drawn.size() >= 5 and not drawn.has(false), "every arrow leaves from a fully drawn bow (%d shots)" % drawn.size())
	check(reached[0] < 0.08, "the hand really gets to the quiver (%.2f m)" % reached[0])
	check(gripped[0], "the hand is empty right after a shot")
	m.facing = 0.0
	check(m._dodge(Vector2(0, -1)) == &"dodge_back" and m._dodge(Vector2(1, 0.2)) == &"dodge_left", "the leap fits its direction")


func warrior_blow() -> void:
	var s := start(Hero.WARRIOR)
	var m: HeroMotion = s[1]
	var c := PlayerCommand.new()
	c.auto_aim = false
	c.aim = Vector2(0, 20)
	var path: Array[Vector3] = []
	var moments: Array[int] = []
	play(s[0], m, c, 6.0, func(shot: bool) -> void:
		if shot and m.shots > 1:
			moments.append(path.size())
		path.append(m.bone_frame(12) * Vector3(0, 0, 1.3)))
	# The blade is fastest around the blow, not somewhere else in the cycle.
	var good := 0
	for at in moments:
		var peak := 0.0
		var when := 0
		for k in range(maxi(at - 28, 1), mini(at + 28, path.size())):
			var fast := path[k].distance_to(path[k - 1])
			if fast > peak:
				peak = fast
				when = k
		good += 1 if absi(when - at) <= 9 else 0
	check(moments.size() >= 4 and good >= moments.size() - 1, "the sword is at full speed when the blow counts (%d of %d)" % [good, moments.size()])


## Mace and axe drop fast, arrive when the rules say so, stand still in whom they hit and do not when they hit nobody.
func heavy_blows() -> void:
	for hero: int in [Hero.PALADIN, Hero.BARBARIAN]:
		for quick: float in [1.0, 2.2]:
			for hits: bool in [true, false]:
				var s := start(hero)
				var sim: RunSim = s[0]
				var m: HeroMotion = s[1]
				sim.players[0].haste = quick
				var c := PlayerCommand.new()
				c.auto_aim = false
				c.aim = Vector2(0, 20)
				var paths: Array = [[], []]
				var moments: Array = []
				play(sim, m, c, 5.0 if hero == Hero.PALADIN else 9.0, func(shot: bool) -> void:
					m.bites = hits
					if shot and m.shots > 2:
						moments.append([paths[0].size(), 0])
					for n in 2:
						paths[n].append(m.bone_frame(12 + n) * Vector3(0, 0, 0.7)))
				var good := 0
				var still := 0.0
				var top := 0.0
				var half := int(sim.players[0].bolt_interval / Hero.of(hero).pace(sim.players[0]) * 30.0)
				for at: Array in moments:
					var path: Array = paths[at[1]]
					var when := 0
					var peak := 0.0
					for k in range(maxi(at[0] - half, 1), mini(at[0] + half, path.size())):
						var fast: float = (path[k] as Vector3).distance_to(path[k - 1])
						if fast > peak:
							peak = fast
							when = k
					good += 1 if absi(when - at[0]) <= 7 else 0
					top += peak
					if at[0] + 5 < path.size():
						still += (path[at[0] + 4] as Vector3).distance_to(path[at[0] + 3])
				var who := "%s at %.1f, %s" % [CharacterRig.HEROES[hero], quick, "hitting" if hits else "missing"]
				check(moments.size() >= 3 and good >= moments.size() - 1, "%s: the weapon is fastest at the blow (%d of %d)" % [who, good, moments.size()])
				if hits and quick == 1.0:
					check(still < top * 0.35, "%s: and then it stands still (%.2f of %.2f m)" % [who, still, top])
				check(m.stuck(sim.players[0]) <= (HeroMotion.HOLD_SHARE * half / 30.0 + 0.01 if hits else 0.0), "%s: never longer than its share" % who)


## Three classes try it; the others move as they did.
func every_body_has_its_weight() -> void:
	var plain := HeroMotion.new()
	for hero in Hero.COUNT:
		var m := HeroMotion.of(hero)
		var same := m.turn == plain.turn and m.hold == 0.0 and m.spring == Vector2.ZERO and m.steps == 1.0 and m.tread == 1.0
		check(same != (hero in [Hero.PALADIN, Hero.BARBARIAN, Hero.ROGUE, Hero.MAGE]), "%s has the weight he should" % CharacterRig.HEROES[hero])
	check(HeroMotion.of(Hero.BARBARIAN).turn < HeroMotion.of(Hero.PALADIN).turn and HeroMotion.of(Hero.PALADIN).turn < HeroMotion.of(Hero.ROGUE).turn, "the heavy one turns last")
	check(HeroMotion.of(Hero.BARBARIAN).size > plain.size * 1.2 and HeroMotion.of(Hero.MAGE).size < plain.size * 0.9, "he is bigger than the others, and the mage smaller")


## What the eye is told of a blow, and that the shader reads it as it was written.
func a_blow_stands_still() -> void:
	var code := FileAccess.get_file_as_string("res://view/shaders/horde.gdshader")
	check(code.contains("const float HEFT = 16.0 / 60.0;") and Horde.HEFT_PART * 16.0 == 1.0, "rules and shader measure it alike")
	for id: StringName in Arsenal.HEFT:
		check(id in Arsenal.LIST and Arsenal.HEFT[id] < 16, "%s is a weapon, and its weight fits" % id)
	var h := Horde.new()
	h.now = 10.0
	var told := func(i: int) -> float:
		var long := absf(h.buffers[i / Horde.SEG][(i % Horde.SEG) * Horde.STRIDE + 17])
		return (long - floorf(long)) * 16.0
	var strike := func(i: int, id: StringName, amount: float) -> void:
		h.source = Arsenal.index(id)
		h.damage(i, amount, Vector2.ZERO, 0)
	var a := h.spawn(0, Vector2(5, 5), 100.0)
	strike.call(a, &"missiles", 1.0)
	check(told.call(a) == 0.0, "a light blow goes through")
	strike.call(a, &"mace", 1.0)
	check(told.call(a) == 4.0 and floorf(absf(h.buffers[0][17])) == absf(h.clip_len[h.clip[a]]), "a mace stops him, and his clip is as long as before")
	h.now += 0.05
	strike.call(a, &"missiles", 1.0)
	check(told.call(a) == 4.0 and is_equal_approx(h.buffers[0][19], 10.0), "what comes meanwhile does not free him")
	h.now += 0.15
	strike.call(a, &"mace", 1.0)
	check(told.call(a) == 0.0, "nor does the next one stop him again at once")
	h.now += 0.5
	strike.call(a, &"mace", 1000.0)
	check(h.clip[a] == Horde.DIE and told.call(a) == 4.0 and is_equal_approx(h.buffers[0][19], 10.7), "the last blow stops whom it kills")
	var big := h.spawn(EnemyTypes.ELITE, Vector2(9, 9), 1e6)
	strike.call(big, &"slam", 1.0)
	check(told.call(big) == float(Horde.HEFT_GIANT), "a giant hardly stops")


## The same fight with and without it: nothing in the rules may depend on what only the eye is told.
func nobody_reckons_with_it() -> void:
	var runs: Array[RunSim] = []
	var bots: Array = []
	for n in 2:
		runs.append(RunSim.new(8, [Hero.PALADIN, Hero.BARBARIAN, Hero.ROGUE]))
		bots.append([Bot.new(1), Bot.new(2), Bot.new(3)])
	var heavy := Horde.heft
	var none := PackedByteArray()
	none.resize(heavy.size())
	var same := true
	var marked := 0
	for k in 60 * 45:
		for n in 2:
			var sim := runs[n]
			Horde.heft = heavy if n == 0 else none
			var all: Array[PlayerCommand] = []
			for slot in 3:
				all.append((bots[n][slot] as Bot).decide(sim, slot))
			sim.tick(all)
			for slot in 3:
				if sim.phase == RunSim.Phase.CHOOSING:
					sim.choose(slot, 0)
		if k % 30 == 0:
			same = same and Snapshot.fingerprint(runs[0]) == Snapshot.fingerprint(runs[1])
			for t in Horde.TYPES:
				for i in runs[0].horde.count[t]:
					var long := runs[0].horde.buffers[t][i * Horde.STRIDE + 17]
					marked += 1 if long != roundf(long) else 0
	Horde.heft = heavy
	check(same and runs[0].kills > 20 and marked > 10, "the fight goes the same way without it (%d kills, %d seen standing)" % [runs[0].kills, marked])


func mage_meteor() -> void:
	var s := start(Hero.MAGE)
	var sim: RunSim = s[0]
	var m: HeroMotion = s[1]
	var c := PlayerCommand.new()
	c.auto_aim = false
	c.aim = Vector2(0, 9)
	c.cast = true
	var raised := [0.0]
	var at_impact := [99.0]
	play(sim, m, c, 1.0, func(_shot: bool) -> void:
		var crystal: float = (m.bone_frame(12) * Vector3(0, 0, 1.08)).y
		raised[0] = maxf(raised[0], crystal)
		if not sim.impacts.is_empty():
			at_impact[0] = crystal)
	check(raised[0] > 1.9, "the staff goes up for the meteor (%.2f m)" % raised[0])
	check(at_impact[0] < raised[0] - 0.8, "and is down when it lands (%.2f m)" % at_impact[0])


## Every monster of every map exists and carries what the horde shader needs: without it nothing is drawn, and nobody says so.
func monsters_can_be_drawn() -> void:
	for map in Maps.LIST.size():
		var fine := true
		for t in Horde.TYPES:
			var mesh := CharacterRig.monster_mesh(t, map)
			fine = fine and mesh != null and (mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_CUSTOM0) != 0 and (mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_CUSTOM2) != 0 and mesh.has_meta("offsets")
		check(fine, "all monsters of %s can be drawn" % Maps.LIST[map]["name"])


## The rules know where he stands. Nobody may walk or strike somewhere else, least of all a king four times as big.
func monsters_stay_where_they_are() -> void:
	var lib: MotionClips = load("res://assets/motion.res")
	var rot: Array[Quaternion] = []
	rot.resize(CharacterRig.ALL_BONES)
	var styles := range(Horde.TYPES)
	styles.append_array(MonsterMotion.KINGS)
	var worst := 0.0
	for style: int in styles:
		for f in 24:
			rot.fill(Quaternion.IDENTITY)
			var hip := MonsterMotion.attack(lib, style, f / CharacterRig.FPS, 0.4, 24 / CharacterRig.FPS, rot)
			worst = maxf(worst, Vector2(hip.x, hip.z).length())
			hip = MonsterMotion.walk(lib, style, f / 24.0, rot)
			worst = maxf(worst, Vector2(hip.x, hip.z).length())
	check(worst < 0.45, "monsters walk and strike where they are (%.2f m off)" % worst)


## Thrown off their feet they are in the air, on the ground and up again when the rules say so, above the place where the rules have them.
func monsters_fly_as_the_rules_say() -> void:
	var code := FileAccess.get_file_as_string("res://view/shaders/horde.gdshader")
	var says := func(what: String) -> float: return float(code.get_slice("uniform float %s = " % what, 1))
	var h := Horde.new()
	check(says.call("death_row") == h.clip_row[Horde.DIE] and says.call("thrown_row") == h.clip_row[Horde.THROWN], "the shader knows where the clips begin")
	check(says.call("air") == Horde.AIR and is_equal_approx(says.call("hurl_time"), Horde.HURL_TIME), "and how long they fly")
	check(absf(h.clip_len[Horde.THROWN] - Horde.DOWN * CharacterRig.FPS) < 0.5 and h.clip_row[Horde.HURLED] == h.clip_row[Horde.THROWN] + 0.5, "the clip lasts as long as they are down")
	var lib: MotionClips = load("res://assets/motion.res")
	var rot: Array[Quaternion] = []
	rot.resize(CharacterRig.ALL_BONES)
	for style in EnemyTypes.WARLORD:
		var fine := true
		var off := 0.0
		var lying := 9.0
		for f in h.clip_len[Horde.THROWN]:
			rot.fill(Quaternion.IDENTITY)
			var hip := MonsterMotion.thrown(lib, style, f / CharacterRig.FPS, rot)
			off = maxf(off, Vector2(hip.x, hip.z).length())
			for q in rot:
				fine = fine and q.is_finite() and absf(q.length() - 1.0) < 0.01
			if absf(f / CharacterRig.FPS - Horde.AIR - Horde.LIE * 0.8) < 0.02:
				lying = (rot[MonsterMotion.CHEST] * Vector3.UP).y
		check(fine and off < 0.3, "%s: every pose of the flight is valid (%.2f m off)" % [CharacterRig.MONSTERS[style], off])
		check(absf(lying) < 0.35, "%s: then he lies on his back (%.2f)" % [CharacterRig.MONSTERS[style], lying])


func sane_poses(hero: int) -> void:
	var s := start(hero)
	var sim: RunSim = s[0]
	var m: HeroMotion = s[1]
	sim.players[0].level = PlayerState.ULT_LEVEL
	var c := PlayerCommand.new()
	c.auto_aim = false
	c.cast = true
	c.ultimate = true
	var fine := [true]
	var above := [true]
	var low := [0.0, 0.0, 0]
	for way: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2(1, 1), Vector2.ZERO]:
		c.move = way
		c.aim = sim.players[0].pos + Vector2(5, 5)
		play(sim, m, c, 2.5, func(_shot: bool) -> void:
			for q in m.pose:
				fine[0] = fine[0] and q.is_finite() and absf(q.length() - 1.0) < 0.01
			for foot: int in [14, 15]:
				above[0] = above[0] and m.bone_place(foot).y > -0.12
				if m.bone_place(foot).y < low[0]:
					low[0] = m.bone_place(foot).y
					low[1] = sim.time)
	check(fine[0], "%s: every pose is valid" % HeroInfo.LIST[hero]["name"])
	check(above[0], "%s: feet stay above the ground (%.2f m at %.2f s)" % [HeroInfo.LIST[hero]["name"], low[0], low[1]])
	var still: Array = m.pose.duplicate()
	m.update(sim.players[0], 0.0, true, 0.0)
	check(still == Array(m.pose), "%s: nothing moves while the game is paused" % HeroInfo.LIST[hero]["name"])
