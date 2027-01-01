class_name BardHero
extends Hero
## Notes that fly through everyone, an echo that rolls out and comes back (E), a finale nobody can stand still for (R).
## Passive "Nakarat": every fourth chord is the chorus. It bursts around him and quickens him and his friends.

const CHORUS := 4
const CHORUS_RADIUS := 3.8
const CHORUS_POWER := 1.5
const TUNE_RADIUS := 10.0
const TUNE_SECONDS := 3.2
const TUNE_HASTE := 0.15        ## see Powers
const TUNE_FEET := 0.08
const ECHO_SPEED := 15.0
const FINALE_EVERY := 0.5
const FINALE_HEAL := 0.02       ## share of full health with every beat, friends too
const LAST_BEAT := 3.0


func setup(p: PlayerState) -> void:
	p.max_hp = 95.0
	p.hp = 95.0
	p.regen = 0.5
	p.bolt_speed = 15.0
	p.bolt_life = 0.8
	p.aim_range = 12.0


func tick(sim: RunSim, slot: int, _ran: float) -> void:
	var p := sim.players[slot]
	if p.finale_left <= 0.0:
		return
	var before := p.finale_left
	p.finale_left = maxf(p.finale_left - RunSim.TICK, 0.0)
	if int(before / FINALE_EVERY) == int(p.finale_left / FINALE_EVERY) and p.finale_left > 0.0:
		return
	var r := p.finale_radius * p.area
	if p.finale_left <= 0.0:
		sim.blast(slot, &"finale", p.pos, r, p.finale_damage * LAST_BEAT, 18.0)
		sim.bursts.append({"at": p.pos, "radius": r, "kind": &"applause", "by": slot})
		return
	sim.horde.dance_area(p.pos, r, FINALE_EVERY + 0.2)
	sim.blast(slot, &"finale", p.pos, r, p.finale_damage)
	sim.bursts.append({"at": p.pos, "radius": r, "kind": &"beat", "by": slot})
	cheer(sim, slot)
	for other in sim.players:
		if other.alive and other.pos.distance_to(p.pos) < r:
			other.heal(other.max_hp * FINALE_HEAL, &"finale", p)
	if p.evolved(&"finale"):
		var near := sim.horde.within(p.pos, r)
		for n in mini(near.size(), 3):
			var j := near[sim.fight_rng.randi() % near.size()]
			var at := Vector2(sim.horde.px[j], sim.horde.pz[j])
			sim.blast(slot, &"finale", at, 1.8 * p.area, p.finale_damage * 1.2)
			sim.bursts.append({"at": at, "radius": 1.8 * p.area, "kind": &"applause", "by": slot})


## Everyone near moves to the tune for a while.
static func cheer(sim: RunSim, slot: int) -> void:
	for other in sim.players:
		if other.alive and other.pos.distance_to(sim.players[slot].pos) < TUNE_RADIUS:
			other.tune_left = TUNE_SECONDS


func shoot(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	fan(sim, slot, p.bolt_count + p.extra, 16.0, p.facing)
	p.strikes += 1
	if p.strikes % CHORUS != 0:
		return
	var r := CHORUS_RADIUS * p.area * (1.35 if p.evolved(&"notes") else 1.0)
	sim.blast(slot, &"notes", p.pos, r, p.bolt_damage * CHORUS_POWER * (1.0 + 0.25 * (p.bolt_count - 1)), 5.0)
	sim.bursts.append({"at": p.pos, "radius": r, "kind": &"beat", "by": slot})
	cheer(sim, slot)


func skill(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	for n in 3 if p.evolved(&"resound") else 1:
		sim.echoes.append({"id": sim.next_id(), "by": slot, "born": sim.time + 0.4 * n, "reach": p.echo_radius * p.area, "damage": p.echo_damage * (1.0 if n == 0 else 0.6),
				"r": 0.5, "back": false, "hit": PackedInt32Array()})


## The waves of all bards: out to their full reach, then back to wherever the bard is by then.
static func tick_echoes(sim: RunSim) -> void:
	for i in range(sim.echoes.size() - 1, -1, -1):
		var e := sim.echoes[i]
		if sim.time < float(e["born"]):
			continue
		var slot: int = e["by"]
		var p := sim.players[slot]
		var back: bool = e["back"]
		var r: float = float(e["r"]) + ECHO_SPEED * RunSim.TICK * (-1.0 if back else 1.0)
		e["r"] = r
		if not p.alive or r < 0.4:
			sim.echoes.remove_at(i)
			continue
		if sim.step % 2 == 0:
			var power := sim.blow(slot)
			var hit: PackedInt32Array = e["hit"]
			sim.horde.source = Arsenal.index(&"resound")
			sim.horde.damage_ring(p.pos, r - 0.9, r + 0.35, float(e["damage"]) * power, -10.0 if back else 9.0, hit, slot)
			sim.horde.loud = false
			e["hit"] = hit
		if not back and r >= float(e["reach"]):
			e["back"] = true
			e["hit"] = PackedInt32Array()


func ultimate(sim: RunSim, slot: int, _c: PlayerCommand) -> void:
	var p := sim.players[slot]
	p.finale_left = p.finale_seconds * p.lasting
	sim.roars.append({"at": p.pos, "radius": p.finale_radius * p.area, "by": slot})


func passive_share(p: PlayerState) -> float:
	return (p.strikes % CHORUS) / float(CHORUS - 1)


func passive_on(p: PlayerState) -> bool:
	return p.strikes % CHORUS == CHORUS - 1
