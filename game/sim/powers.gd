class_name Powers
extends RefCounted
## Bonuses that come and go: ancient powers with a rhythm, and the commander's boons.
## Every tick they are worked out afresh; only the difference to the last tick is written into the player's numbers.

const GLUTTON_MEAL := 40.0      ## health stolen for every percent of damage
const GLUTTON_TOP := 0.4
const HEART_REGEN := 0.06       ## of full health a second, "Çılgın Kalp"


static func tick(sim: RunSim, slot: int, ran: float) -> void:
	var p := sim.players[slot]
	var might := 0.0
	var haste := 0.0
	var area := 0.0
	var feet := 0.0
	var armor := 0.0
	var regen := 0.0
	var extra := 0
	p.plates_left = maxf(p.plates_left - RunSim.TICK, 0.0)
	p.feast_left = maxf(p.feast_left - RunSim.TICK, 0.0)
	p.study_left = maxf(p.study_left - RunSim.TICK, 0.0)
	p.bloom_left = maxf(p.bloom_left - RunSim.TICK, 0.0)
	p.fleet = maxf(p.fleet - RunSim.TICK * 0.08, 0.0)
	p.walked += ran
	p.still = 0.0 if p.moving else p.still + RunSim.TICK
	for id: StringName in p.ranks:
		match id:
			&"plates":
				if p.plates_left <= 0.0:
					p.plates = 0
				armor += 1.5 * p.plates
			&"mania": extra += maxi(p.level - p.mark_level, 0) / 6
			&"collector": might += 0.05 * p.collected
			&"feast":
				if p.feast_left > 0.0:
					might += 0.35
					haste += 0.35
					area += 0.4
					feet += 0.3
			&"wheel":
				match int(sim.time / 8.0) % 5:
					0: feet += 0.3
					1: haste += 0.35
					2: area += 0.5
					3: extra += 3
					4: regen += 4.0
			&"bloom":
				if sim.horde.crits[slot] > 0:
					p.bloom = mini(p.bloom + sim.horde.crits[slot], 60)
					p.bloom_left = 5.0
				if p.bloom_left <= 0.0:
					p.bloom = 0
				area += minf(p.bloom * 0.012, 0.6)
			&"nomad":
				var steps := int(p.walked / 150.0)
				if steps > p.camps:
					p.camps = steps
					p.max_hp += 3.0
				might += 0.03 * p.camps
				area += 0.02 * p.camps
			&"tide": haste += 0.2 + 0.4 * Exact.sine(sim.time * 0.5)
			&"scholar":
				if sim.gems.picked[slot] > 0:
					p.study = mini(p.study + sim.gems.picked[slot], 15)
					p.study_left = 4.0
				if p.study_left <= 0.0:
					p.study = 0
				might += 0.02 * p.study
				feet += 0.01 * p.study
			&"momentum": feet += -0.12 + 0.02 * maxi(p.level - p.mark_level, 0)
			&"statue":
				haste += minf(p.still * 0.35, 1.4)
				if p.still > 0.5:
					p.hp = maxf(p.hp - 3.0 * RunSim.TICK, 1.0)
			&"sprinter": might += maxf(p.speed / maxf(p.mark_speed, 0.1) - 1.0, 0.0) * 0.8
			&"glutton": might += minf(floorf(p.stolen / GLUTTON_MEAL) * 0.01, GLUTTON_TOP)
			&"overdrive": regen += p.max_hp * HEART_REGEN
			&"vacuum":
				if int(sim.time / 45.0) != int((sim.time - RunSim.TICK) / 45.0):
					sim.loot.vacuum(sim, slot)
	sim.horde.crits[slot] = 0
	feet += p.fleet
	if p.tune_left > 0.0:
		p.tune_left -= RunSim.TICK
		haste += BardHero.TUNE_HASTE
		feet += BardHero.TUNE_FEET
	if p.warp_left > 0.0:
		p.warp_left -= RunSim.TICK
		haste += TimeHero.WARP_HASTE
		feet += TimeHero.WARP_FEET
	var jade := p.jade_armor if p.jade_left > 0.0 else 0.0
	armor += jade
	p.t_jade = jade
	if jade > 0.0:
		feet += p.jade_feet
	match p.boon:
		&"overload":
			area += 0.6
			extra += 4
		&"gale": feet += 0.6
		&"frenzy": haste += 1.0
	if p.star_left > 0.0:                       # of everything else, whatever it comes from
		area += (p.area - p.t_area + area) * p.star
	p.might += might - p.t_might
	p.haste += haste - p.t_haste
	p.area += area - p.t_area
	p.speed += feet * PlayerState.SPEED - p.t_speed
	p.armor += armor - p.t_armor
	p.regen += regen - p.t_regen
	p.extra += extra - p.t_extra
	p.t_might = might
	p.t_haste = haste
	p.t_area = area
	p.t_speed = feet * PlayerState.SPEED
	p.t_armor = armor
	p.t_regen = regen
	p.t_extra = extra
	_boon(sim, slot)


static func give(sim: RunSim, slot: int, id: StringName) -> void:
	var p := sim.players[slot]
	p.boon = id
	p.boon_left = Boons.SECONDS * p.boon_time
	if id == &"aegis":
		p.shield_to(p.max_hp * 1.5, &"aegis")
		p.shield_until = sim.time + p.boon_left


static func _boon(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	if p.boon == &"":
		return
	p.boon_left -= RunSim.TICK
	if p.boon_left <= 0.0:
		p.boon = &""
		return
	match p.boon:
		&"juggernaut":
			p.shelter(0.15, &"juggernaut", slot)
			if sim.step % 5 == 0:
				sim.blast(slot, &"dragonfire", p.pos, 2.2, 26.0 * Waves.hp_scale(minf(sim.time, Waves.RUN_SECONDS)), 26.0)
		&"fireballs":
			if sim.step % 11 == 0:
				var j := sim.horde.nearest(p.pos, 17.0)
				if j >= 0:
					var way := (Vector2(sim.horde.px[j], sim.horde.pz[j]) - p.pos).normalized()
					var i := sim.bolts.launch(p.pos + way * 0.7, way * 20.0, 0.95, 20.0 * Waves.hp_scale(minf(sim.time, Waves.RUN_SECONDS)) * sim.blow(slot), slot, Bolts.FIREBALL, false)
					sim.horde.loud = false
					if i >= 0:
						sim.bolts.splash[i] = 1.8 * p.area
						sim.bolts.from[i] = Arsenal.index(&"dragonfire")
		&"frostwave":
			if sim.step % 95 == 0:
				sim.horde.freeze_area(p.pos, 7.5 * p.area, 1.1)
				sim.blast(slot, &"dragonfire", p.pos, 7.5 * p.area, 14.0 * Waves.hp_scale(minf(sim.time, Waves.RUN_SECONDS)), 3.0)
				sim.bursts.append({"at": p.pos, "radius": 7.5 * p.area, "kind": &"winter", "by": slot})


static func on_kill(sim: RunSim, slot: int, type: int, at: Vector2) -> void:
	var p := sim.players[slot]
	match p.boon:
		&"leech": p.heal(1.5, &"leech")
		&"bounty":
			p.bounty += 1
			if p.bounty % 9 == 0:
				sim.loot.drop(sim, Loot.COIN, at)
	if p.ranks.has(&"tax") and sim.fight_rng.randf() < 0.035:
		sim.blast(slot, &"tax", at, 2.2 * p.area, 24.0 * Waves.hp_scale(minf(sim.time, Waves.RUN_SECONDS)), 6.0)
		sim.bursts.append({"at": at, "radius": 2.2 * p.area, "kind": &"fire", "by": slot})
		if sim.fight_rng.randf() < 0.25:
			sim.loot.drop(sim, Loot.COIN, at)
	if p.ranks.has(&"picnic") and sim.fight_rng.randf() < 0.006:
		sim.loot.drop(sim, Loot.POTION, at, slot, &"picnic")
	if p.ranks.has(&"hunter") and type >= EnemyTypes.ELITE:
		sim.later.append({"time": sim.time + 0.7, "what": &"hunter", "by": slot, "at": at})
