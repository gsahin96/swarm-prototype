class_name RogueHero
extends Hero
## Quick short-range knives, shadow step (E), dance of daggers (R).
## Passive "Kan Dansı": kills in a row speed up feet and hands; being hit costs half of it.

const COMBO_TOP := 30.0
const COMBO_SECONDS := 2.5
const COMBO_RATE := 0.02        ## attack speed per kill in a row
const COMBO_FEET := 0.007
const STEP_RANGE := 8.0
const STEP_SECONDS := 0.1
const DANCE_EVERY := 0.12
const DANCE_RADIUS := 9.0


func setup(p: PlayerState) -> void:
	p.max_hp = 95.0
	p.hp = 95.0
	p.crit = 0.12
	p.bolt_speed = 24.0
	p.bolt_life = 0.36
	p.aim_range = 9.0


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	p.combo_left = maxf(p.combo_left - RunSim.TICK, 0.0)
	if p.combo_left == 0.0:
		p.combo = maxf(p.combo - RunSim.TICK * 12.0, 0.0)
	if p.dance_left <= 0.0:
		return
	var before := p.dance_left
	p.dance_left = maxf(p.dance_left - RunSim.TICK, 0.0)
	p.shelter(0.1, &"dance", slot)
	if int(before / DANCE_EVERY) == int(p.dance_left / DANCE_EVERY):
		return
	var near := sim.horde.within(p.pos, DANCE_RADIUS * p.area)
	for n in p.dance_targets:
		if near.is_empty():
			return
		var j := near[sim.fight_rng.randi() % near.size()]
		var at := Vector2(sim.horde.px[j], sim.horde.pz[j])
		sim.blast(slot, &"dance", at, 1.1, p.dance_damage)
		sim.cuts.append({"at": at, "slot": slot, "evolved": p.evolved(&"dance")})


func fire_rate(p: PlayerState) -> float:
	return 1.0 + p.combo * COMBO_RATE


func run_speed(p: PlayerState) -> float:
	return p.speed * (1.0 + p.combo * COMBO_FEET) * (1.2 if p.dance_left > 0.0 else 1.0)


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	fan(sim, slot, p.bolt_count + p.extra, 9.0, p.facing)


## Through the shadows to the cursor, cutting at both ends.
func skill(sim: RunSim, slot: int, c: PlayerCommand) -> void:
	var p := sim.players[slot]
	var way := (target(p, c) - p.pos).limit_length(STEP_RANGE)
	if way.length() < 0.5:
		way = Exact.facing(p.facing) * STEP_RANGE
	var to := sim.horde.terrain.keep(p.pos + way, PlayerState.RADIUS)
	p.facing = Exact.yaw_of(way)
	way = to - p.pos
	for at: Vector2 in [p.pos, to]:
		sim.blast(slot, &"step", at, p.step_radius * p.area, p.step_damage, 4.0)
		sim.bursts.append({"at": at, "radius": p.step_radius * p.area, "kind": &"shadow", "by": slot})
	if p.evolved(&"step"):
		sim.add_zone(&"shadow", &"step", slot, p.pos, 3.6 * p.area, p.step_damage * 0.28, 0.35, 3.2 * p.lasting, true)
	p.dash_left = STEP_SECONDS - RunSim.TICK * 0.5        # exactly six ticks
	p.dash_dir = way.normalized()
	p.dash_speed = way.length() / STEP_SECONDS
	sim.leaps.append({"at": p.pos, "dir": p.dash_dir, "hero": ROGUE, "by": slot})


func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	p.dance_left = p.dance_seconds * p.lasting
	p.shelter(0.1, &"dance", slot)


func on_kill(p: PlayerState) -> void:
	p.combo = minf(p.combo + 1.0, COMBO_TOP)
	p.combo_left = COMBO_SECONDS


func on_hurt(p: PlayerState) -> void:
	p.combo *= 0.5


func passive_share(p: PlayerState) -> float:
	return p.combo / COMBO_TOP


func passive_on(p: PlayerState) -> bool:
	return p.combo >= COMBO_TOP * 0.5
