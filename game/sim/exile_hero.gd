class_name ExileHero
extends Hero
## A broken greatsword held together by runes, three strides in a row that cut (E), the sword made whole again (R).
## Passive "Rün Gücü": every stride loads the blade. The next blows are harder and throw a splinter of light ahead.

const GIANT_SLAYER := 1.8
const EXTRA_ARC := 30.0
const RUNES := 3                ## at most this many loaded blows
const RUNE_POWER := 1.45
const SPLINTER := 0.8
const STEP_SECONDS := 0.17
const STEP_SPEED := 21.0
const LAST_STEP_SPEED := 25.0
const TOGETHER := 3.2           ## seconds between two strides that still count as one dance
const STUN := 1.0
const LAST_SHIELD := 0.1        ## of full health
const WHOLE_REACH := 1.35
const WHOLE_POWER := 1.3
const WIND_ARMS := 3


func setup(p: PlayerState) -> void:
	p.max_hp = 112.0
	p.hp = 112.0
	p.regen = 0.35
	p.armor = 1.0
	p.aim_range = 4.6


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	p.wing_left = maxf(p.wing_left - RunSim.TICK, 0.0)
	if p.wing_left <= 0.0 and p.dash_left <= 0.0:
		p.wing = 0
	if p.wing_due and p.dash_left <= RunSim.TICK * 1.5:
		p.wing_due = false
		_land(sim, slot)
	if p.whole_left <= 0.0:
		return
	p.whole_left = maxf(p.whole_left - RunSim.TICK, 0.0)
	if p.whole_left <= 0.0:
		wind(sim, slot)


func _land(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	var last := p.wing == 3
	var r := p.wing_radius * Sockets.wide(p, Stones.E) * (1.3 if last else 1.0)
	var at := p.pos + Exact.facing(p.facing) * r * 0.4
	if last:                                # first held, then hurt: the moonstone asks for that
		sim.horde.freeze_area(at, r, STUN * Sockets.long(p, Stones.E))
	sim.blast(slot, &"wings", at, r, p.wing_damage * (1.6 if last else 1.0), 9.0 if last else 3.0)
	sim.bursts.append({"at": at, "radius": r, "kind": &"rune" if last else &"gust", "by": slot})
	if not last:
		return
	p.shield_to(maxf(p.shield, minf(p.shield + p.max_hp * LAST_SHIELD, p.max_hp * 0.4)), &"wings")
	p.shield_until = maxf(p.shield_until, sim.time + 4.0)
	if p.evolved(&"wings"):
		sim.add_zone(&"whirl", &"wings", slot, at, 3.0 * Sockets.wide(p, Stones.E), p.wing_damage * 0.35, 0.3, 1.8 * Sockets.long(p, Stones.E), true)
	p.wing = 0


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	var whole := p.whole_left > 0.0
	var loaded := p.runes > 0
	p.strikes += 1
	var far := WarriorHero.reach(p) * (WHOLE_REACH if whole else 1.0)
	p.aim_range = far + 1.2
	var arc := minf(p.blade_arc + p.extra * EXTRA_ARC, 360.0)
	var power := sim.blow(slot) * (WHOLE_POWER if whole else 1.0) * (RUNE_POWER if loaded else 1.0)
	sim.horde.source = Arsenal.index(&"runeblade")
	sim.horde.damage_arc(p.pos, p.facing, deg_to_rad(arc), far, p.bolt_damage * power, GIANT_SLAYER, 2.0, slot)
	if loaded or (p.evolved(&"runeblade") and p.strikes % 2 == 0):
		p.runes = maxi(p.runes - 1, 0)
		for n in 1 + p.extra / 2 + (2 if p.evolved(&"runeblade") else 0):
			var spread := (n - (p.extra / 2 + (2 if p.evolved(&"runeblade") else 0)) * 0.5) * 0.3
			var i := sim.bolts.launch(p.pos + Exact.facing(p.facing + spread) * 1.3, Exact.facing(p.facing + spread) * 18.0, 0.5, p.bolt_damage * SPLINTER * power, slot, Bolts.SPLINTER, p.evolved(&"runeblade"))
			if i >= 0:
				sim.bolts.pierce[i] = 1000
				sim.bolts.reach[i] = 0.8 * p.area
				sim.bolts.from[i] = Arsenal.index(&"runeblade")
				sim.bolts.loud[i] = 1 if sim.horde.loud else 0
	sim.horde.loud = false
	sim.swings.append({"slot": slot, "arc": arc, "reach": far, "raging": whole or loaded, "evolved": p.evolved(&"runeblade")})


## One stride towards the cursor and a cut at its end. The third goes further and knocks everybody off their feet.
func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var dir := (target(p, c) - p.pos).normalized()
	if dir == Vector2.ZERO:
		dir = Exact.facing(p.facing)
	p.wing = p.wing % 3 + 1
	p.wing_left = TOGETHER
	p.wing_due = true
	p.facing = Exact.yaw_of(dir)
	p.dash_left = STEP_SECONDS * (1.25 if p.wing == 3 else 1.0)
	p.dash_speed = LAST_STEP_SPEED if p.wing == 3 else STEP_SPEED
	p.dash_dir = dir
	p.runes = mini(p.runes + 1, RUNES)
	p.bolt_wait = minf(p.bolt_wait, p.dash_left + 0.05)
	sim.leaps.append({"at": p.pos, "dir": dir, "hero": EXILE, "by": slot})


## The blade whole again: longer, harder. When it breaks up it goes out as a storm.
func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	p.whole_left = p.whole_seconds * p.lasting
	p.runes = RUNES
	sim.blast(slot, &"reforge", p.pos, 4.0 * p.area, p.whole_damage * 0.5, 14.0)
	sim.bursts.append({"at": p.pos, "radius": 4.0 * p.area, "kind": &"rune", "by": slot})


static func wind(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	if not p.alive:
		return
	var arms := WIND_ARMS + (4 if p.evolved(&"reforge") else 0) + p.extra
	var j := sim.horde.nearest(p.pos, 14.0)
	var ahead := Exact.yaw_of(Vector2(sim.horde.px[j], sim.horde.pz[j]) - p.pos) if j >= 0 else p.facing
	for n in arms:
		var way := Exact.facing(ahead + (n - (arms - 1) * 0.5) * (0.28 if arms < 6 else TAU / arms))
		var i := sim.bolts.launch(p.pos + way, way * 20.0, 0.75, p.whole_damage * sim.blow(slot), slot, Bolts.SPLINTER, true)
		if i >= 0:
			sim.bolts.pierce[i] = 1000
			sim.bolts.reach[i] = 1.3 * p.area
			sim.bolts.from[i] = Arsenal.index(&"reforge")
			sim.bolts.loud[i] = 1 if sim.horde.loud else 0
		sim.horde.loud = false
	sim.bursts.append({"at": p.pos, "radius": 3.0 * p.area, "kind": &"rune", "by": slot})


func passive_share(p: PlayerState) -> float:
	return p.runes / float(RUNES)


func passive_on(p: PlayerState) -> bool:
	return p.runes > 0
