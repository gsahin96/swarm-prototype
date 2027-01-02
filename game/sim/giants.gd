class_name Giants
extends RefCounted
## Special blows of elites and the black knight, always shown on the ground first. No state of its own:
## sim.giants keeps, per enemy uid, when it may strike again.

const ELITE_EVERY := 5.5
const ELITE_RADIUS := 2.6
const ELITE_DAMAGE := 20.0
const KNIGHT_EVERY := 4.0
const RANGE := 11.0


static func tick(sim: RunSim) -> void:
	var h := sim.horde
	for t: int in [EnemyTypes.ELITE, EnemyTypes.WARLORD]:
		for i in range(t * Horde.SEG, t * Horde.SEG + h.count[t]):
			if h.state[i] != Horde.ALIVE or h.frozen[i] > h.now or h.clip[i] == Horde.THROWN:
				continue
			var next: float = sim.giants.get(h.uid[i], 0.0)
			if next == 0.0:
				sim.giants[h.uid[i]] = sim.time + 2.5
				continue
			var here := Vector2(h.px[i], h.pz[i])
			var aim := sim.prey(here)
			if sim.time < next or here.distance_to(aim) > RANGE:
				continue
			h.swing(i)
			if t == EnemyTypes.ELITE:
				sim.giants[h.uid[i]] = sim.time + ELITE_EVERY
				sim.add_strike(aim, ELITE_RADIUS, 0.95, sim.enemy_blow(ELITE_DAMAGE), false, 0.0, &"elite")
			else:
				sim.giants[h.uid[i]] = sim.time + KNIGHT_EVERY
				_knight(sim, here, aim, &"slayer" if h.uid[i] == sim.slayer else &"warlord")


static func _knight(sim: RunSim, here: Vector2, aim: Vector2, who: StringName) -> void:
	var harm := sim.enemy_blow(ELITE_DAMAGE)
	if sim.fight_rng.randf() < 0.5:
		for turn: float in [-0.35, 0.0, 0.35]:
			sim.add_line(here, Exact.turned((aim - here).normalized(), turn), 15.0, 1.1, 0.95, harm, false, who)
	else:
		sim.add_strike(aim, 3.0, 0.95, harm, false, 0.0, who)
		for n in 3:
			sim.add_strike(aim + Exact.from_angle(sim.fight_rng.randf() * TAU) * 4.6, 2.6, 1.15 + 0.2 * n, harm, false, 0.0, who)
