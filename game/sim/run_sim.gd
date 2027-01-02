class_name RunSim
extends RefCounted
## One run of the game: all rules, no nodes, no input, no drawing.
## Advance it with tick(commands), one PlayerCommand per player, 60 times a second.
## Only this class (later: only the co-op host) spawns, damages, drops and levels.

enum Phase { PLAYING, CHOOSING, LOST, WON }

const TICK := 1.0 / 60.0
## Whose doing something was, where it was no player's: see what happened below.
const FOE := -1
const NOBODY := -2
const ARENA := 50.0                 ## no map reaches further than this from the middle, see Terrain for the edge itself
const OUT_OF_SIGHT := 22.0          ## the horde appears beyond the edge, and not where anybody sees it happen
const CLIMB_BACK := 15.0            ## metres per second for someone whose leap ended beyond the edge
const BOSS_AIM_SAFETY := 3.5
const CAST_RANGE := 26.0          ## covers everything on screen
const METEOR_DELAY := 0.55
const OFFERS := 3
const GUIDE_SPEED := 3.4
const LEECH_LOW := 0.35             ## of full health: below it whoever steals life steals twice as much
const REROLL := 4                   ## a pick of this number draws the cards again

var phase := Phase.PLAYING
var step := 0
var time := 0.0
var players: Array[PlayerState] = []
var horde: Horde
var bolts := Bolts.new()
var gems := Gems.new()
var kills := 0
var xp_bank := 0.0                  ## fractions of XP not yet handed out, wisdom included
var choice_left := 0.0              ## seconds to pick a card, party only
var boss: Boss                      ## null until the horde phase is over
var boss_arrives := INF
var victory_at := INF
var area_dealt := 0.0               ## health removed by meteors and rain this tick
var next_elite := Waves.FIRST_ELITE
var spawn_budget := 0.0
var tides := true                   ## they come in waves, see Waves; off on stages and in tests
var calm := false                   ## the pause that runs has been announced
var spawn_rng := RandomNumberGenerator.new()
var offer_rng := RandomNumberGenerator.new()
var fight_rng := RandomNumberGenerator.new()
## Meteors on their way down: at, radius, damage, lands (sim time), by
var meteors: Array[Dictionary] = []
## Arrows raining on a spot: id, at, radius, damage, until, next, by
var rains: Array[Dictionary] = []
## Areas that go on hurting or healing: id, kind, at, radius, damage, every, next, until, born, by, source, evolved, heal
var zones: Array[Dictionary] = []
## Kegs, flasks and birds that have not arrived yet, see Gear.
var fuses: Array[Dictionary] = []
var hammers: Array[Dictionary] = []
## Second waves of evolved ultimates: time, what, by, at
var later: Array[Dictionary] = []
## Blows about to land on the players: id, line, at, dir, length, radius, born, lands, damage, boss, friendly
var strikes: Array[Dictionary] = []
var giants: Dictionary[int, float] = {}     ## see Giants
var shots := EnemyShots.new()
var loot: Loot
var stone_rng := RandomNumberGenerator.new()    ## who finds which stone
var quest: Quest                    ## the tower that stands now, or null
var tasks_left: Array[int] = []
var trials_left: Array[int] = []
var quests_done := 0                ## tasks and trials together
var tasks_done := 0
var trials_done := 0
var boons_done := 0
var knights_done := 0
var elites_done := 0               ## the black knight included
var seals_done := 0
var rites_done := 0
var next_quest := 0
var map := 0                        ## see Maps
var structure: Structure
var pets: Array[Dictionary] = []    ## see Pets
var riders: Array[Dictionary] = []  ## ghost cavalry under way, see Gear
var echoes: Array[Dictionary] = []  ## rings of sound around the bards, see BardHero
var peals: Array[Dictionary] = []   ## waves of the Bell of Doom, see Peal
var guide := Vector2.ZERO           ## the commander walks the map and fights along
var guide_was := Vector2.ZERO
var guide_goal := Vector2(10, 0)
var guide_next := 0.0
var next_formation := 0
var level := 0                      ## Difficulty
var perks: Array = []               ## per player, see Perks
var throne := false                 ## the party stands at the king's place, not on the map any more
var closing := INF                  ## how far from the middle of it the ground is still safe, and where that stops
var closing_to := INF
var hoops: Array[Dictionary] = []   ## what the king fills it with, see Hazards
var beams: Array[Dictionary] = []
var pools: Array[Dictionary] = []
var warlord_health := 1.0           ## full health of the black knight, for his bar
var slayer := 0                     ## uid of the executioner while he lives: he looks like the knight but is not him
var slayer_health := 1.0
var last_id := 0
# What happened this tick, for the view. `by` is the player whose doing it was, FOE for an enemy, NOBODY for the map and its
# helpers: what an enemy does is drawn red, and what a friend does can be hidden.
var impacts: Array[Dictionary] = []     ## at, radius, by
var warnings: Array[Dictionary] = []    ## at, radius, delay, by: a meteor on its way
var novas: Array[Dictionary] = []       ## at, radius, seconds, by
var leaps: Array[Dictionary] = []       ## at, dir, hero, by: archer leaps and warrior charges
var swings: Array[Dictionary] = []      ## slot, arc, reach, raging
var roars: Array[Dictionary] = []       ## at, radius, by
var dangers: Array[Dictionary] = []     ## strikes that just appeared on the ground
var landed: Array[Dictionary] = []      ## strikes that just hit
var cancelled: Array[Dictionary] = []   ## strikes that will not come after all
var bursts: Array[Dictionary] = []      ## at, radius, kind, by: every other round effect
var zaps: Array[Dictionary] = []        ## from (INF = the sky), at, evolved, by
var cuts: Array[Dictionary] = []        ## at, slot, evolved: the rogue's dance
var miracles: Array[Dictionary] = []    ## at, radius, by
var warnings_bell: Array[Dictionary] = []       ## at, by: the bell is about to ring here
var cracked: Array[Dictionary] = []     ## ice armour or its shield bursting: at, radius, by
var thorns: Array[Dictionary] = []     ## druid: at, radius, evolved, by
var threads: Array[Dictionary] = []    ## from, at, by, kind: blood on its way to whoever draws it, the warden's hook, time turned back
var slams: Array[Dictionary] = []      ## at, dir, length, by, evolved: an arm of the deep comes down
var gleams: Array[Dictionary] = []      ## at, id, by, slot: a stone helps this player
var stones_fell: Array[Dictionary] = []         ## at, id, slot: a stone for this player fell here
var taken: Array[Dictionary] = []       ## loot picked up: kind, at, slot, amount
var news: Array[StringName] = []        ## things to tell the player
var hurt := PackedFloat32Array()        ## damage taken per player slot


## `perk_ranks` holds one array per player (see Perks), or nothing.
func _init(seed_value := 0, heroes: Array[int] = [Hero.MAGE], perk_ranks: Array = [], difficulty := 0, where := 0) -> void:
	map = Maps.clean(where)
	level = clampi(difficulty, 0, Difficulty.NAMES.size() - 1)
	perks = perk_ranks
	spawn_rng.seed = seed_value
	offer_rng.seed = seed_value + 1
	fight_rng.seed = seed_value + 3
	stone_rng.seed = seed_value + 5
	horde = Horde.new(seed_value + 2)
	structure = Structure.new(map)
	horde.terrain = Terrain.new(map, Maps.WELLS[map] + structure.spots())
	loot = Loot.new(seed_value + 4, horde.terrain)
	var home: Vector2 = Maps.HOMES[map]
	guide = horde.terrain.settle(home + Vector2(6, 6), 1.0)
	guide_was = guide
	guide_goal = guide
	tasks_left.assign(Quest.TASKS)
	trials_left.assign(Quest.TRIALS)
	hurt.resize(heroes.size())
	for i in heroes.size():
		var p := PlayerState.new()
		p.hero = heroes[i]
		Hero.of(p.hero).setup(p)
		Traits.apply(p)
		p.born_regen = p.regen
		p.born_armor = p.armor
		Upgrades.starter(p)
		if i < perks.size():
			Perks.apply(p, perks[i])
		p.pos = home + Vector2(i * 1.5, 0.0)
		p.prev_pos = p.pos
		players.append(p)
		Sockets.forge(self, i)


func tick(commands: Array[PlayerCommand]) -> void:
	_clear_events()
	for i in players.size():
		players[i].gone = commands[i].gone
		if players[i].gone:
			players[i].alive = false
	if phase == Phase.CHOOSING:
		_take_picks(commands)
		return
	if phase != Phase.PLAYING:
		return
	step += 1
	time += TICK
	for i in players.size():
		if players[i].alive:
			_tick_player(i, commands[i])
		elif not players[i].gone:
			_tick_downed(i)
	if step % 2 == 0:
		_spawn()
		_tick_horde()
	if boss and victory_at == INF:
		boss.tick(self)
		Hazards.tick(self)
	_land_strikes()
	shots.tick(self)
	_land_meteors()
	_rain()
	Gear.tick_world(self)
	_tick_zones()
	_tick_later()
	Peal.tick(self)
	TimeHero.remember(self)
	BardHero.tick_echoes(self)
	bolts.tick(TICK, horde, players)
	Pets.tick(self)
	loot.tick(self)
	structure.tick(self)
	_tick_guide()
	Sockets.tick_world(self)
	_collect_deaths()                   # after everything that can kill, or a death would go unnoticed
	_drink()
	_tick_quest()
	if victory_at == INF:
		_offer_levels()
	_add_xp(gems.tick(TICK, players), Waves.WORTH)
	_check_end()


func choose(slot: int, index: int) -> void:
	var p := players[slot]
	if phase == Phase.CHOOSING and index == REROLL - 1 and p.rerolls > 0 and p.offers.size() == OFFERS:
		p.rerolls -= 1
		p.picks += 1                    # a new choice: the old key press must not count for it
		_roll(p, p.offers)
		return
	if phase != Phase.CHOOSING or index < 0 or index >= p.offers.size():
		return
	_take_card(p, index)
	_offer_levels()


func _take_card(p: PlayerState, index: int) -> void:
	Upgrades.apply(p, p.offers[index])
	match p.offer_kind:
		&"rune": p.pending_runes -= 1
		&"chest": p.pending_chests -= 1
		_: p.pending_levels -= 1
	p.picks += 1
	p.offers.clear()


func next_id() -> int:
	last_id += 1
	return last_id


# --- dealing damage ---------------------------------------------------------------------------

## The multiplier for one blow of this player. Rolls the critical hit and marks it in horde.loud;
## whoever deals the damage sets that back.
func blow(slot: int) -> float:
	var p := players[slot]
	var m := maxf(p.might, 0.2)
	if p.ranks.has(&"wind"):
		m *= 1.3 if p.moving else 0.85
	if p.ranks.has(&"bulwark"):
		m *= 1.0 + p.armor * 0.02
	horde.loud = p.crit > 0.0 and fight_rng.randf() < p.crit
	return m * p.crit_power if horde.loud else m


## Hurts every enemy in a circle in the name of a weapon. Returns how many were hit.
func blast(slot: int, id: StringName, at: Vector2, radius: float, damage: float, push := 0.0) -> int:
	var power := blow(slot)
	horde.source = Arsenal.index(id)
	var hits := horde.damage_area(at, radius, damage * power, push, slot)
	horde.loud = false
	return hits


func add_zone(kind: StringName, id: StringName, slot: int, at: Vector2, radius: float, damage: float, every: float, seconds: float, evolved: bool) -> Dictionary:
	var z := {"id": next_id(), "kind": kind, "at": at, "radius": radius, "damage": damage, "every": every, "next": time + every * 0.5,
			"born": time, "until": time + seconds, "by": slot, "source": id, "evolved": evolved, "heal": 0.0}
	zones.append(z)
	return z


func _tick_zones() -> void:
	var before := horde.dealt
	for i in range(zones.size() - 1, -1, -1):
		var z := zones[i]
		if time >= float(z["until"]):
			zones.remove_at(i)
			if z["kind"] == &"walls" and z["evolved"]:
				LanternHero.fall(self, z)
			elif z["kind"] == &"warp" and z["evolved"]:
				horde.freeze_area(z["at"], z["radius"], 1.8)
				blast(z["by"], z["source"], z["at"], z["radius"], float(z["damage"]) * 5.0, 2.0)
				bursts.append({"at": z["at"], "radius": z["radius"], "kind": &"clock", "by": z["by"]})
			if z["kind"] == &"fort" and z["evolved"]:
				blast(z["by"], z["source"], z["at"], float(z["radius"]) * 1.25, float(z["damage"]) * 6.0, 18.0)
				bursts.append({"at": z["at"], "radius": float(z["radius"]) * 1.25, "kind": &"holy", "by": z["by"]})
			continue
		if z["kind"] == &"pool" and players[z["by"]].pool_left <= 0.0:
			z["until"] = time                       # he came up, or fell
			continue
		if z["kind"] in [&"ward", &"pool"] and players[z["by"]].alive:
			z["at"] = players[z["by"]].pos        # it goes where the priest goes, and stays where he falls
		if time < float(z["next"]):
			continue
		z["next"] = float(z["next"]) + float(z["every"])
		var at: Vector2 = z["at"]
		var r: float = z["radius"]
		if z["kind"] == &"walls":
			LanternHero.stand(self, z)
			continue
		var hushed := Sockets.hush(self, z)
		var hits := blast(z["by"], z["source"], at, r, z["damage"])
		if hushed >= 0:
			horde.armed[hushed] = 1
		match z["kind"]:
			&"poison":
				horde.slow_area(at, r, 0.5 if z["evolved"] else 0.0)
			&"vines":
				horde.root_area(at, r, 0.65)
			&"trail":
				if z["evolved"] and hits > 0:
					var runner := players[z["by"]]
					runner.fleet = minf(runner.fleet + 0.01 * mini(hits, 4), 0.25)
					runner.shield_to(minf(runner.bare() + 0.5 * mini(hits, 4), maxf(runner.bare(), 25.0)), &"trail")
					runner.shield_until = maxf(runner.shield_until, time + 5.0)
			&"pool", &"blood":
				horde.slow_area(at, r, 0.5)
				if players[z["by"]].pos.distance_to(at) < r + 0.5:
					players[z["by"]].steal(mini(hits, BloodHero.POOL_MOUTHS) * BloodHero.POOL_HEAL, &"pool", time, BloodHero.BRIM)
			&"warp":
				horde.slow_area(at, r, 0.5)
				for p in players:
					if p.alive and p.pos.distance_to(at) < r + 0.4:
						p.warp_left = 0.4
			&"fort":
				horde.slow_area(at, r, 0.6)
			&"whirl":
				horde.pull_area(at, r * 1.6)
			&"ward":
				horde.slow_area(at, r, 0.6)
				for p in players:
					if p.alive and p.pos.distance_to(at) < r + 0.4:
						p.heal(float(z["heal"]) * float(z["every"]), &"ward", players[z["by"]])
				if z["evolved"]:
					var near := horde.within(at, r)
					for n in mini(near.size(), 2):
						var j := near[fight_rng.randi() % near.size()]
						Gear._zap(self, z["by"], z["source"], Vector2(horde.px[j], horde.pz[j]), 1.5, float(z["damage"]) * 1.6, 0)
	area_dealt += horde.dealt - before


## Those who steal life get their share of what they did this tick, twice as much while they are badly hurt.
func _drink() -> void:
	for slot in players.size():
		var p := players[slot]
		if p.leech <= 0.0:
			continue
		var greedy := 2.0 if p.hp < p.max_hp * LEECH_LOW else 1.0
		p.leech_left = minf(p.leech_left + p.leech_top * greedy * TICK, p.leech_top * greedy)
		var gain := minf(horde.drawn[slot] * p.leech * greedy, p.leech_left)
		if gain <= 0.0 or not p.alive:
			continue
		p.leech_left -= gain
		var free := p.max_hp - p.hp
		p.stolen += minf(gain, free)
		p.heal_mixed(gain, [[Care.PASSIVE, p.born_leech], [&"drain", Arsenal.LIST[&"drain"]["add"]["leech"] * p.rank(&"drain")], [&"thirst", Upgrades.THIRST if p.ranks.has(&"thirst") else 0.0],
				[&"brim", Upgrades.BRIM_LEECH if p.ranks.has(&"brim") else 0.0], [&"glutton", Upgrades.GLUTTON_LEECH if p.ranks.has(&"glutton") else 0.0]])
		p.over_brim(gain - free, &"brim", time)
	horde.drawn.fill(0.0)


func _tick_later() -> void:
	for i in range(later.size() - 1, -1, -1):
		var l := later[i]
		if time < float(l["time"]):
			continue
		later.remove_at(i)
		match l["what"]:
			&"ice": MageHero.burst(self, l["by"], l["at"], 1.2)
			&"miracle": PriestHero.shine(self, l["by"], players[l["by"]].pos)
			&"hunter":
				blast(l["by"], &"hunter", l["at"], 5.5, 70.0 * Waves.hp_scale(_wave_time()), 14.0)
				bursts.append({"at": l["at"], "radius": 5.5, "kind": &"fire", "by": l["by"]})
			&"bell": Peal.ring(self, l["by"])
			&"quake": BarbarianHero.quake(self, l["by"], l["at"], l["size"])
			&"ripple": BarbarianHero.ripple(self, l["by"], l["at"], l["from"], l["to"])
			&"thorn": DruidHero.thorn(self, l["by"], l["at"], l["damage"])
			&"vines": DruidHero.grow(self, l["by"], l["at"], 0.85)
			&"plague": BloodHero.burst(self, l["by"], l["at"], l["size"], l["again"])
			&"smash": PaladinHero.smash(self, l["by"], l["n"], l["yaw"], l["at"])
			&"windfall":
				blast(l["by"], &"windgate", l["at"], Structure.WIND_RADIUS, 55.0 * Waves.hp_scale(_wave_time()), 20.0)
				bursts.append({"at": l["at"], "radius": Structure.WIND_RADIUS, "kind": &"gust", "by": RunSim.NOBODY})


# --- blows against the players ------------------------------------------------------------------

## What an enemy's special blow is worth right now.
func enemy_blow(base: float) -> float:
	return base * Waves.damage_scale(_wave_time()) * Party.pick(Party.DAMAGE, party())


## `cause` is who strikes (see Perils), `by` the player in whose name it hurts the horde.
func add_strike(at: Vector2, radius: float, delay: float, damage: float, by_boss := false, friendly := 0.0, cause := &"", by := 0) -> void:
	_announce({"id": next_id(), "line": false, "at": at, "dir": Vector2.ZERO, "length": 0.0, "radius": radius,
			"born": time, "lands": time + delay, "damage": damage, "boss": by_boss, "friendly": friendly, "cause": &"boss" if by_boss else cause, "by": by})


func add_line(at: Vector2, dir: Vector2, length: float, half_width: float, delay: float, damage: float, by_boss := false, cause := &"") -> void:
	_announce({"id": next_id(), "line": true, "at": at, "dir": dir, "length": length, "radius": half_width,
			"born": time, "lands": time + delay, "damage": damage, "boss": by_boss, "friendly": 0.0, "cause": &"boss" if by_boss else cause, "by": 0})


func _announce(strike: Dictionary) -> void:
	strikes.append(strike)
	dangers.append(strike)


## What lands at the same moment hurts a player once, with its hardest blow. The arms of a fan overlap close to
## whoever strikes; added up they would kill anybody at a stroke.
func _land_strikes() -> void:
	var worst := PackedFloat32Array()
	worst.resize(players.size())
	var whose: Array[StringName] = []
	whose.resize(players.size())
	for i in range(strikes.size() - 1, -1, -1):
		var s := strikes[i]
		if time < float(s["lands"]):
			continue
		strikes.remove_at(i)
		landed.append(s)
		for slot in players.size():
			if float(s["damage"]) > worst[slot] and Boss.covers(s, players[slot].pos, PlayerState.RADIUS * 0.5):
				worst[slot] = s["damage"]
				whose[slot] = s["cause"]
		if float(s["friendly"]) > 0.0:
			horde.source = Arsenal.index(&"powder")
			horde.damage_area(s["at"], s["radius"], s["friendly"], 9.0, s["by"])
	for slot in players.size():
		if worst[slot] > 0.0:
			hurt_player(slot, worst[slot], false, whose[slot])


# --- quests and gold ----------------------------------------------------------------------------

func add_gold(amount: float) -> void:
	for slot in players.size():
		var p := players[slot]
		p.gold += amount * p.greed * Difficulty.GOLD[level]
		if p.ranks.has(&"midas") and p.alive:
			p.heal(amount * 1.5, &"midas")


func _tick_quest() -> void:
	if throne:
		quest = null
		return
	if quest == null:
		if next_quest < Waves.TOWERS.size() and time >= float(Waves.TOWERS[next_quest][0]) and boss_arrives == INF:
			var family: int = Waves.TOWERS[next_quest][1]
			next_quest += 1
			_raise_tower(family)
		return
	var state := quest.tick(self)
	if boss_arrives < INF and state == 0:
		state = -1
	if state == 0:
		return
	var over := quest
	quest = null
	if state < 0:
		news.append(&"tower_gone" if not over.taken else (&"quest_cut" if time >= Waves.RUN_SECONDS else &"quest_failed"))
		return
	match over.family:
		Quest.Family.BOON:
			for slot in players.size():
				if not players[slot].gone:
					Powers.give(self, slot, over.boon)
			boons_done += 1
			news.append(&"boon")
		Quest.Family.TASK:
			quests_done += 1
			tasks_done += 1
			add_gold(20.0)
			for p in players:
				if not p.gone:
					p.pending_runes += 1
			news.append(&"quest_done")
			_offer_levels()
		Quest.Family.TRIAL:
			quests_done += 1
			trials_done += 1
			var at := nearest_player(over.tower)
			loot.drop(self, Loot.SOUL, at + Vector2(0, -2.6))
			for side: float in [-1.0, 1.0]:
				loot.drop(self, Loot.CHEST, at + Vector2(side * 2.8, -2.0))
				loot.drop(self, Loot.PURSE, at + Vector2(side * 1.6, -3.4))
			news.append(&"trial_done")


func _raise_tower(family: int) -> void:
	var kind := Quest.HOLD
	if family != Quest.Family.BOON:
		var left := tasks_left if family == Quest.Family.TASK else trials_left
		if left.is_empty():
			left.assign(Quest.TASKS if family == Quest.Family.TASK else Quest.TRIALS)
		var at := loot.rng.randi() % left.size()
		# The siege, the wave and the executioner are too much for the very first trial; they stand at the odd places.
		if family == Quest.Family.TRIAL and left.size() == Quest.TRIALS.size():
			at = [0, 2, 4][loot.rng.randi() % 3]
		kind = left[at]
		left.remove_at(at)
	quest = Quest.new(family, kind, free_spot(nearest_player(Vector2.ZERO), 11.0, 17.0), time)
	if family == Quest.Family.BOON:
		var names := Boons.LIST.keys()
		quest.boon = names[loot.rng.randi() % names.size()]
	news.append([&"tower_boon", &"tower_task", &"tower_trial"][family])


## Somewhere open, this far from a place.
func free_spot(from: Vector2, near: float, far: float) -> Vector2:
	var best := from
	var most := -INF
	for attempt in 20:
		var at := from + Exact.from_angle(loot.rng.randf() * TAU) * loot.rng.randf_range(near, far)
		var room := minf(-5.0 - horde.terrain.edge(at), 0.0)         # how much is missing, 0 = a good place
		for spot: Vector2 in structure.spots():
			room += minf(spot.distance_to(at) - 7.5, 0.0)
		if room > most:
			most = room
			best = at
		if room >= 0.0:
			break
	return horde.terrain.settle(best, 3.4, 1.8)


## The commander walks from place to place and shoots what comes near him. The king is not his business.
func _tick_guide() -> void:
	guide_was = guide
	if throne:
		return
	var way := guide_goal - guide
	if way.length() < 1.0:
		guide_goal = free_spot(nearest_player(guide), 4.0, 13.0)
	else:
		guide = horde.terrain.keep(horde.terrain.push(guide + way.normalized() * GUIDE_SPEED * TICK, 0.5), 0.5)
		if guide.distance_to(guide_was) < GUIDE_SPEED * TICK * 0.3:
			guide_goal = free_spot(guide, 5.0, 12.0)
	if time < guide_next or victory_at < INF:
		return
	guide_next = time + 0.75
	var near := horde.nearest(guide, 13.0)
	if near < 0:
		return
	var storm := int(time) % 24 < 3
	var slot := nearest_slot(guide)
	for n in 5 if storm else 1:
		var at := Vector2(horde.px[near], horde.pz[near]) + (Exact.from_angle(fight_rng.randf() * TAU) * 2.5 if n > 0 else Vector2.ZERO)
		horde.source = Arsenal.index(&"guide")
		horde.damage_area(at, 1.3, 13.0 * Waves.hp_scale(_wave_time()), 3.0, slot)
		zaps.append({"from": guide, "at": at, "evolved": false, "by": NOBODY})


# --- the party ----------------------------------------------------------------------------------

## How many are really playing: the measure for difficulty.
func party() -> int:
	var n := 0
	for p in players:
		n += 0 if p.gone else 1
	return maxi(n, 1)


func _take_picks(commands: Array[PlayerCommand]) -> void:
	for i in players.size():
		if commands[i].pick > 0:
			choose(i, commands[i].pick - 1)
	if players.size() > 1 and phase == Phase.CHOOSING:
		choice_left -= TICK
		if choice_left <= 0.0:
			for i in players.size():
				if not players[i].offers.is_empty():
					choose(i, offer_rng.randi() % players[i].offers.size())
	_offer_levels()


## Friends next to a fallen player lift him up; without help it takes much longer.
func _tick_downed(slot: int) -> void:
	var p := players[slot]
	p.prev_pos = p.pos
	p.moving = false
	var helpers := 0
	var friend := -1
	for i in players.size():
		if players[i].alive:
			friend = i
			if players[i].pos.distance_to(p.pos) < Party.REVIVE_RADIUS:
				helpers += 1
	if friend < 0:
		return
	if helpers > 0:
		p.revive += TICK * helpers / Party.REVIVE_SECONDS
	else:
		p.revive = maxf(p.revive - TICK * 0.25, 0.0)
	p.returns_in -= TICK
	if p.revive >= 1.0:
		get_up(slot)
	elif p.returns_in <= 0.0:
		if p.pos.length() > closing:            # nobody gets up in the lava
			p.pos = players[friend].pos
		get_up(slot)


func get_up(slot: int) -> void:
	var p := players[slot]
	p.prev_pos = p.pos
	p.alive = true
	p.hp = p.max_hp * Party.RETURN_HEALTH
	p.revive = 0.0
	p.dash_left = 0.0
	p.gather_left = 0.0
	p.safe_left = Party.SAFE_SECONDS
	p.safe_from = &""
	news.append(&"back_up")


func _clear_events() -> void:
	horde.dealt = 0.0
	bolts.dealt = 0.0
	area_dealt = 0.0
	horde.hits.clear()
	horde.deaths.clear()
	horde.attacks.clear()
	horde.throws.clear()
	horde.kegs.clear()
	horde.thuds.clear()
	bursts.clear()
	warnings_bell.clear()
	cracked.clear()
	thorns.clear()
	threads.clear()
	slams.clear()
	zaps.clear()
	cuts.clear()
	miracles.clear()
	taken.clear()
	gleams.clear()
	stones_fell.clear()
	bolts.pops.clear()
	impacts.clear()
	warnings.clear()
	novas.clear()
	leaps.clear()
	swings.clear()
	roars.clear()
	dangers.clear()
	landed.clear()
	cancelled.clear()
	news.clear()
	hurt.fill(0.0)


func _tick_player(slot: int, c: PlayerCommand) -> void:
	var p := players[slot]
	var hero := Hero.of(p.hero)
	p.prev_pos = p.pos
	p.auto_aim = c.auto_aim
	p.safe_left = maxf(p.safe_left - TICK, 0.0)
	var move := c.move.limit_length(1.0)
	p.moving = move.length_squared() > 0.01
	var velocity := move * hero.run_speed(p)
	if p.dash_left > 0.0:
		p.dash_left -= TICK
		velocity = p.dash_dir * p.dash_speed
	p.pos = (p.pos + velocity * TICK).clampf(-ARENA - 3.0, ARENA + 3.0)
	if p.dash_left <= 0.0:
		p.pos = _on_ground(horde.terrain.push(p.pos, PlayerState.RADIUS))
	p.heal_mixed(p.regen * TICK, Care.regen(p))
	var ran := p.pos.distance_to(p.prev_pos)
	Sockets.tick(self, slot)
	Powers.tick(self, slot, ran)
	hero.tick(self, slot, ran)
	horde.stand[slot] = p.pos
	horde.keen[slot] = (0.35 if p.ranks.has(&"sniper") else 0.0) - (0.25 if p.ranks.has(&"brawler") else 0.0)
	horde.giant[slot] = 0.3 if p.ranks.has(&"hunter") else 0.0
	_fade_pearl(slot)
	if p.shield > 0.0 and time >= p.shield_until and p.shield_parts.get(&"pearl", 0.0) < p.shield:
		_drop_shield(slot)
	var busy := p.boon == &"juggernaut"
	if not busy:
		Gear.tick(self, slot)
	p.thorns_wait = maxf(p.thorns_wait - TICK, 0.0)
	p.auto = c.auto_aim
	var heavy := hero.windup(p) if c.auto_aim and not busy else 0.0
	var waited := p.bolt_wait
	p.bolt_wait -= TICK * hero.pace(p)
	p.skill_wait = maxf(p.skill_wait - TICK * p.recovery(Stones.E), 0.0)
	p.ult_wait = maxf(p.ult_wait - TICK * p.recovery(Stones.R), 0.0)
	var to_aim := c.aim - p.pos
	if not c.auto_aim and to_aim.length_squared() > 0.01:
		p.facing = Exact.yaw_of(to_aim)
	elif heavy > 0.0:
		_take_aim(slot, hero, heavy, waited, move)
	elif c.auto_aim and p.moving and p.bolt_wait < p.bolt_interval - 0.25:
		p.facing = Exact.yaw_of(move)
	if busy:
		p.bolt_wait = maxf(p.bolt_wait, 0.1)
		return
	if p.bolt_wait <= 0.0:
		_shoot(slot, c.auto_aim and heavy <= 0.0)
	if p.charge_top > 1:
		# Several uses can be saved up; the wait is then for the next one.
		if p.charges < p.charge_top and p.skill_wait <= 0.0:
			p.charges += 1
			p.skill_wait = p.skill_cooldown if p.charges < p.charge_top else 0.0
		if c.cast and p.charges > 0 and p.dash_left <= 0.0:
			p.charges -= 1
			p.casts += 1
			if p.skill_wait <= 0.0:
				p.skill_wait = p.skill_cooldown
			Sockets.cast(self, slot, Stones.E, c)
	elif c.cast and p.skill_wait <= 0.0:
		p.skill_wait = p.skill_cooldown
		p.casts += 1
		Sockets.cast(self, slot, Stones.E, c)
	if c.ultimate and p.ult_wait <= 0.0 and p.level >= PlayerState.ULT_LEVEL:
		p.ult_wait = p.ult_cooldown
		Sockets.cast(self, slot, Stones.R, c)


## Nobody walks over the edge. A leap may cross a gap; whoever comes down in it is pulled back, quickly but not at once.
func _on_ground(at: Vector2) -> Vector2:
	var terrain := horde.terrain
	if terrain.edge(at) > -PlayerState.RADIUS:
		at = at.move_toward(terrain.keep(at, PlayerState.RADIUS), CLIMB_BACK * TICK)
	return boss.rite.block(at) if boss and boss.rite else at


const AIM_AHEAD := 2.2          ## metres beyond his reach: they come closer while the weapon is on its way
const AIM_TURN := 7.0           ## radians per second
const AIM_LIFTED := 0.4         ## this much of the windup is left when it hangs over his shoulder; there it waits for somebody in reach

## Auto aim for a weapon that takes its time. Whoever it is meant for is chosen as it begins, and he turns towards him while he lifts
## it; then it falls where he looks. Otherwise a great axe would jump to the other side in the middle of the blow, whenever
## somebody else is nearer or he runs elsewhere.
func _take_aim(slot: int, hero: Hero, windup: float, waited: float, move: Vector2) -> void:
	var p := players[slot]
	if p.bolt_wait > p.bolt_interval - hero.drag(p):
		return                                           # it still drags him along
	if p.bolt_wait > windup:
		if p.moving and p.bolt_interval - hero.drag(p) - windup > 0.3:     # time enough to look where he goes
			p.facing = _turned(p.facing, Exact.yaw_of(move))
		p.mark = 0
		return
	var j := _marked(p)
	if j < 0:
		j = _choose(p, p.aim_range + AIM_AHEAD)
	if j < 0:                                            # nobody: he lets it down again
		p.mark = 0
		p.bolt_wait = minf(waited + TICK * hero.pace(p), windup)
		if p.moving:
			p.facing = _turned(p.facing, Exact.yaw_of(move))
		return
	p.mark = horde.uid[j] + 1
	var to := Vector2(horde.px[j], horde.pz[j]) - p.pos
	if to.length_squared() > 0.01:
		p.facing = _turned(p.facing, Exact.yaw_of(to))
	if p.bolt_wait < windup * AIM_LIFTED and waited >= windup * AIM_LIFTED and horde.nearest(p.pos, p.aim_range + 0.5) < 0:
		p.bolt_wait = windup * AIM_LIFTED


func _turned(from: float, to: float) -> float:
	return wrapf(from + clampf(wrapf(to - from, -PI, PI), -AIM_TURN * TICK, AIM_TURN * TICK), -PI, PI)


## Whom the blow is meant for, if he is still there.
func _marked(p: PlayerState) -> int:
	if p.mark > 0:
		for j in horde._around(p.pos, p.aim_range + AIM_AHEAD + 1.0):
			if horde.uid[j] == p.mark - 1 and horde.state[j] == Horde.ALIVE:
				return j
	return -1


## The nearest, and rather one in front of him than one behind; the boss, unless somebody is about to reach him.
func _choose(p: PlayerState, far: float) -> int:
	var best := -1
	var least := INF
	for j in horde._around(p.pos, far):
		if horde.state[j] != Horde.ALIVE:
			continue
		var to := Vector2(horde.px[j], horde.pz[j]) - p.pos
		var off := to.length()
		if off > 0.01 and off <= far:
			off += 0.7 * absf(wrapf(Exact.yaw_of(to) - p.facing, -PI, PI))
		if off < least and to.length() <= far:
			least = off
			best = j
	return _prefer_boss(p, best) if best >= 0 else -1


func _shoot(slot: int, auto_aim: bool) -> void:
	var p := players[slot]
	if auto_aim:
		var j := horde.nearest(p.pos, p.aim_range)
		if j < 0:
			p.bolt_wait = 0.0
			return
		j = _prefer_boss(p, j)
		p.facing = Exact.yaw_of(Vector2(horde.px[j], horde.pz[j]) - p.pos)
	p.bolt_wait = p.bolt_interval
	Hero.of(p.hero).shoot(self, slot)


## Auto aim goes for the boss, unless someone is about to reach the player.
func _prefer_boss(p: PlayerState, closest: int) -> int:
	if boss == null or victory_at < INF:
		return closest
	var to_boss := p.pos.distance_to(Vector2(horde.px[Boss.INDEX], horde.pz[Boss.INDEX]))
	var to_closest := p.pos.distance_to(Vector2(horde.px[closest], horde.pz[closest]))
	return Boss.INDEX if to_boss < p.aim_range and to_closest > BOSS_AIM_SAFETY else closest


func _land_meteors() -> void:
	var before := horde.dealt
	for i in range(meteors.size() - 1, -1, -1):
		var m := meteors[i]
		if time >= float(m["lands"]):
			var near := Array(horde._around(m["at"], m["radius"])).filter(func(j: int) -> bool: return horde.state[j] == Horde.ALIVE)
			blast(m["by"], &"meteor", m["at"], m["radius"], m["damage"], 12.0)
			for j: int in near:                # whom it kills flies out of the crater, burning
				if horde.state[j] != Horde.ALIVE:
					var out := Vector2(horde.px[j], horde.pz[j]) - (m["at"] as Vector2)
					horde.send(j, out.normalized() if out.length() > 0.05 else Exact.from_angle(horde.uid[j] * 0.7), 0.0, MageHero.CRATER, Arsenal.HEFT[&"meteor"] / 60.0)
			impacts.append({"at": m["at"], "radius": m["radius"], "by": m["by"]})
			if m.get("burns", false):
				add_zone(&"fire", &"meteor", m["by"], m["at"], float(m["radius"]) * 0.8, float(m["damage"]) * 0.07, 0.4, 3.0 * Sockets.long(players[m["by"]], Stones.E), true)
			meteors.remove_at(i)
	area_dealt += horde.dealt - before


func _rain() -> void:
	var before := horde.dealt
	for i in range(rains.size() - 1, -1, -1):
		var r := rains[i]
		if time >= float(r["until"]):
			rains.remove_at(i)
			if r["fire"]:
				add_zone(&"fire", &"rain", r["by"], r["at"], r["radius"], float(r["damage"]) * 0.6, 0.4, 3.0, true)
		elif time >= float(r["next"]):
			r["next"] = float(r["next"]) + ArcherHero.RAIN_EVERY
			horde.slow_area(r["at"], r["radius"], 0.4)
			blast(r["by"], &"rain", r["at"], r["radius"], r["damage"])
	area_dealt += horde.dealt - before


func _spawn() -> void:
	if victory_at < INF:
		return
	if time >= Waves.RUN_SECONDS and boss == null:
		_bring_boss()
		return
	var rest := resting()
	if rest != calm:
		calm = rest
		if rest or not Waves.resting(time):     # a trial ends the pause as well, but that is no new wave
			news.append(&"breath" if rest else &"wave")
	if boss:                                # at the king's place nobody else comes
		return
	var missing := int(Waves.target_alive(time, party()) * Difficulty.ENEMIES[level]) - horde.alive if not rest else 0
	spawn_budget = minf(spawn_budget + Waves.spawns_per_second(time, party()) * TICK * 2.0, 12.0)
	var tough := Party.pick(Party.HEALTH, party()) * Difficulty.HEALTH[level] * Maps.TOUGH[map]
	for i in mini(missing, int(spawn_budget)):
		spawn_budget -= 1.0
		var t := Waves.pick_type(_wave_time(), spawn_rng.randf())
		horde.spawn(t, _spawn_point(), EnemyTypes.HP[t] * Waves.hp_scale(_wave_time()) * tough)
	if time >= next_elite:
		var type := EnemyTypes.WARLORD if next_elite == Waves.WARLORD_AT else EnemyTypes.ELITE
		next_elite += Waves.ELITE_EVERY
		var health := giant_health(type)
		horde.spawn(type, _spawn_point(), health)
		if type == EnemyTypes.WARLORD:
			warlord_health = health
			news.append(&"warlord_here")
	if next_formation < Waves.FORMATIONS.size() and time >= float(Waves.FORMATIONS[next_formation][0]):
		var kind: StringName = Waves.FORMATIONS[next_formation][1]
		next_formation += 1
		news.append(kind)
		if kind == &"ring":
			ring()
		else:
			_stampede()


## The pause between two waves: nobody new comes, but whoever is there fights on. A trial knows no pause: whoever wakes the
## cursed tower calls the horde.
func resting() -> bool:
	return tides and boss == null and boss_arrives == INF and Waves.resting(time) and not (quest and quest.taken and quest.family == Quest.Family.TRIAL)


func giant_health(type: int) -> float:
	return EnemyTypes.HP[type] * Waves.hp_scale(_wave_time()) * Party.pick(Party.BOSS_HEALTH, party()) * Difficulty.HEALTH[level] * Maps.TOUGH[map]


## Everyone at once from all sides of the map.
func ring() -> void:
	var amount := mini(int((16.0 + time / 20.0) * Party.pick(Party.ENEMIES, party())), Waves.MAX_ALIVE - horde.alive)
	var tough := Party.pick(Party.HEALTH, party()) * Difficulty.HEALTH[level] * Maps.TOUGH[map]
	var gates := horde.terrain.gates
	for n in amount:
		horde.spawn(EnemyTypes.GRUNT, gates[n * gates.size() / amount], EnemyTypes.HP[EnemyTypes.GRUNT] * Waves.hp_scale(_wave_time()) * tough * 1.6)


## A dense pack of goblins from one side.
func _stampede() -> void:
	var from := _spawn_point()
	var tough := Party.pick(Party.HEALTH, party()) * Difficulty.HEALTH[level] * Maps.TOUGH[map]
	for n in mini(int(36 * Party.pick(Party.ENEMIES, party())), Waves.MAX_ALIVE - horde.alive):
		var at := horde.terrain.beyond(from + Vector2((n % 6) * 1.0 - 2.5, (n / 6) * 1.0 - 2.5), Terrain.GATE_NEAR)
		horde.spawn(EnemyTypes.RUNNER, at, EnemyTypes.HP[EnemyTypes.RUNNER] * Waves.hp_scale(_wave_time()) * tough)


## The horde stops growing stronger once the boss is here.
func _wave_time() -> float:
	return minf(time, Waves.RUN_SECONDS)


## The horde falls apart, a few quiet seconds pass in which everything left behind comes to the party, then it stands
## before the king.
func _bring_boss() -> void:
	if boss_arrives == INF:
		boss_arrives = time + Waves.BOSS_ARRIVES_AFTER
		calm = false
		horde.scatter()
		news.append(&"boss_coming")
		loot.vacuum(self, nearest_slot(Vector2.ZERO))
		for d in loot.items:
			if int(d["kind"]) == Loot.CHEST and int(d["to"]) < 0:
				d["to"] = nearest_slot(d["at"])
	elif time >= boss_arrives:
		_cross()


## Everybody, the fallen as well, stands at the king's place; nothing of the map comes along.
func _cross() -> void:
	throne = true
	horde.terrain = Terrain.new(map, [], true)
	horde.clear()
	for list: Array in [strikes, meteors, rains, zones, fuses, hammers, later, riders, echoes, peals, loot.items]:
		list.clear()
	shots.count = 0
	bolts.count = 0
	gems.count = 0
	gems.dirty = true
	giants.clear()
	slayer = 0
	quest = null
	loot.wells.clear()
	structure.close()
	for slot in players.size():
		var p := players[slot]
		if not p.alive and not p.gone:
			get_up(slot)
		p.pos = Vector2((slot - (players.size() - 1) * 0.5) * 2.0, 17.0)
		p.prev_pos = p.pos
		p.facing = PI
		p.dash_left = 0.0
		p.gather_left = 0.0
		p.pool_left = 0.0
		p.wing_due = false
		p.trace.clear()
		p.carrying = &""
		p.sacks = 0
		p.safe_left = maxf(p.safe_left, Boss.INTRO)
	pets.assign(pets.filter(func(d: Dictionary) -> bool: return not d["kind"] in [&"trap", &"tentacle", &"totem"]))
	for d in pets:
		d["at"] = players[d["by"]].pos + Vector2(1.5, 1.0)
		d["was"] = d["at"]
		d["foe"] = -1
	boss = Boss.new(spawn_rng.randi(), time, party(), level, map)
	horde.spawn(EnemyTypes.BOSS, Kings.SEAT if Kings.seated(map) else Vector2(0, -7), boss.max_hp)
	news.append(&"boss_here")


## Nobody should see enemies pop up, wherever the friends are.
func _out_of_sight(at: Vector2) -> bool:
	for p in players:
		if p.alive and p.pos.distance_to(at) < OUT_OF_SIGHT:
			return false
	return true


func nearest_player(from: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var best_d := INF
	for p in players:
		if p.alive and p.pos.distance_squared_to(from) < best_d:
			best_d = p.pos.distance_squared_to(from)
			best = p.pos
	return best


## Whom a giant or a king goes for: the nearest, unless somebody challenges him.
func prey(from: Vector2) -> Vector2:
	var at := nearest_player(from)
	var best := from.distance_to(at)
	for p in players:
		if p.alive and p.guard_left > 0.0 and p.pos.distance_to(from) - WarriorHero.TAUNT < best:
			best = p.pos.distance_to(from) - WarriorHero.TAUNT
			at = p.pos
	return at


## The living player closest to a place, the first one if nobody stands.
func nearest_slot(from: Vector2) -> int:
	var best := 0
	var best_d := INF
	for slot in players.size():
		if players[slot].alive and players[slot].pos.distance_squared_to(from) < best_d:
			best_d = players[slot].pos.distance_squared_to(from)
			best = slot
	return best


## Beyond the edge of the map, where nobody is looking, and rather on the side of some living player: the horde always comes
## from outside. It runs while it is far away (Horde.HURRY), so the way in costs no time.
func _spawn_point() -> Vector2:
	var living := players.filter(func(p: PlayerState) -> bool: return p.alive)
	var centre: Vector2 = living[spawn_rng.randi() % living.size()].pos if living else Vector2.ZERO
	var gates := horde.terrain.gates
	var best := Vector2.INF
	var farthest := gates[0]
	var found := 0
	for attempt in 16:
		var at := gates[spawn_rng.randi() % gates.size()]
		if at.distance_squared_to(centre) > farthest.distance_squared_to(centre):
			farthest = at
		if not _out_of_sight(at):
			continue
		if best == Vector2.INF or at.distance_squared_to(centre) < best.distance_squared_to(centre):
			best = at
		found += 1
		if found == 3:
			break
	return best if best != Vector2.INF else farthest


func _tick_horde() -> void:
	var targets := PackedVector2Array()
	var slots := PackedInt32Array()
	var lures := PackedFloat32Array()           # stays empty unless somebody challenges them
	for i in players.size():
		if players[i].alive:
			targets.append(players[i].pos)
			slots.append(i)
	if players.any(func(p: PlayerState) -> bool: return p.guard_left > 0.0):
		for i in slots:
			lures.append(WarriorHero.TAUNT if players[i].guard_left > 0.0 else 0.0)
	horde.haste = Waves.haste(_wave_time()) * Difficulty.SPEED[level]
	horde.tick(TICK * 2.0, targets, slots, lures)
	for i in range(0, horde.attacks.size(), 2):
		hurt_player(horde.attacks[i], enemy_blow(EnemyTypes.DAMAGE[horde.attacks[i + 1]]), false, Perils.of_type(self, horde.attacks[i + 1]))
	for i in range(0, horde.throws.size(), 3):
		var from := Vector2(horde.throws[i], horde.throws[i + 1])
		var way := (players[int(horde.throws[i + 2])].pos - from).normalized()
		shots.throw(from + way, way * 7.0, enemy_blow(EnemyTypes.CASTER_DAMAGE), 1)
	for i in range(0, horde.kegs.size(), 2):
		var at := Vector2(horde.kegs[i], horde.kegs[i + 1])
		_drop_keg(at, nearest_slot(at))         # he who lured the bomber here
	Giants.tick(self)


func _drop_keg(at: Vector2, by: int) -> void:
	if victory_at == INF:
		add_strike(at, EnemyTypes.KEG_RADIUS, EnemyTypes.KEG_SECONDS, enemy_blow(EnemyTypes.KEG_DAMAGE), false, EnemyTypes.KEG_FRIENDLY * Waves.hp_scale(_wave_time()), &"keg", by)


## The only place players lose health. `bare`: armour does not help. `cause`: what it was, see Perils.
## What is spared is noted for the table after the run, at most a whole life for one blow: the king's last word is endless.
func hurt_player(slot: int, amount: float, bare := false, cause := &"") -> void:
	var p := players[slot]
	if not p.alive or victory_at < INF:
		return
	amount *= Difficulty.DAMAGE[level] * (1.0 if bare else Difficulty.BLOWS)
	var lost := amount if bare else maxf(amount - p.armor, amount * 0.25)
	var dashing := p.dash_left > 0.0 and cause != &"rite"          # nobody gets out of a king's demand by leaping just then
	if dashing or p.safe_left > 0.0:
		if dashing:
			p.ward(minf(lost, p.max_hp), Arsenal.HERO_SKILL[p.hero])
		elif p.safe_from != &"":
			p.ward(minf(lost, p.max_hp), p.safe_from, players[p.safe_by])
		return
	if not bare and p.armor > 0.0:
		p.ward_mixed(minf(amount - lost, p.max_hp), Care.armor(p))
	var fort := fort_at(p.pos)
	if not fort.is_empty():
		p.ward(minf(lost * PaladinHero.FORT_SHARE, p.max_hp), &"fort", players[fort["by"]])
		lost *= 1.0 - PaladinHero.FORT_SHARE
	if p.gather_left > 0.0:
		p.ward(minf(lost * BarbarianHero.GATHER_SHARE, p.max_hp), &"slam")
		lost *= 1.0 - BarbarianHero.GATHER_SHARE
	if p.guard_left > 0.0:
		p.ward(minf(lost * WarriorHero.GUARD_SHARE, p.max_hp), &"roar")
		lost *= 1.0 - WarriorHero.GUARD_SHARE
	p.hp -= lost
	if lost > 1.0 and p.ice_ready and cause != &"rite":          # the price of a king's demand is paid by everybody
		p.ice_ready = false
		p.hp += lost
		p.ward(minf(lost, p.max_hp), &"icearmor")
		_crack(slot)
		if p.evolved(&"icearmor"):
			p.shield_to(maxf(p.bare(), 25.0 + p.max_hp * 0.15), &"icearmor")
			p.shield_until = time + 5.0
			p.shield_icy = true
		p.shelter(0.25, &"icearmor", slot)
		return
	if p.shield > 0.0:
		var soaked := minf(p.shield, lost)
		p.hp += soaked
		lost -= soaked
		p.shield_off(soaked, players)
		if p.shield <= 0.0:
			_drop_shield(slot)
	if p.ranks.has(&"plates") and lost > 1.0:
		p.plates = mini(p.plates + 1, 8)
		p.plates_left = 7.0
	hurt[slot] += lost
	if lost > 1.0:
		Hero.of(p.hero).on_hurt(p)
	if p.ranks.has(&"thorns") and p.thorns_wait <= 0.0:
		p.thorns_wait = 0.5
		blast(slot, &"thorns", p.pos, 3.2 * p.area, 30.0 * Waves.hp_scale(_wave_time()), 6.0)
		bursts.append({"at": p.pos, "radius": 3.2 * p.area, "kind": &"thorns", "by": slot})
	if p.wrath_left > 0.0:                      # the barbarian does not know when he is dead
		p.ward(minf(1.0 - p.hp, p.max_hp), &"wrath")
		p.hp = maxf(p.hp, 1.0)
	if p.hp <= 0.0 and p.ranks.has(&"phoenix") and not p.reborn:
		p.reborn = true
		p.hp = 0.0
		p.heal(p.max_hp * 0.5, &"phoenix")
		p.shelter(2.5, &"phoenix", slot)
		blast(slot, &"phoenix", p.pos, 7.0, 120.0 * Waves.hp_scale(_wave_time()), 16.0)
		bursts.append({"at": p.pos, "radius": 7.0, "kind": &"dragon", "by": slot})
		news.append(&"reborn")
	if p.hp <= 0.0:
		p.hp = 0.0
		p.alive = false
		p.felled_by = cause
		p.downs += 1
		p.revive = 0.0
		p.returns_in = minf(Party.RETURN_FIRST + Party.RETURN_STEP * (p.downs - 1), Party.RETURN_MAX)
		if players.size() > 1:
			news.append(&"friend_down")


## The paladin's fortress over this place, or nothing.
func fort_at(at: Vector2) -> Dictionary:
	for z in zones:
		if z["kind"] == &"fort" and at.distance_to(z["at"]) < float(z["radius"]):
			return z
	return {}


func _crack(slot: int) -> void:
	var p := players[slot]
	var s := Arsenal.stats(&"icearmor", maxi(p.rank(&"icearmor"), 1))
	var r: float = float(s["size"]) * p.area
	blast(slot, &"icearmor", p.pos, r, s["damage"], 4.0)
	horde.freeze_area(p.pos, r, float(s["seconds"]) * p.lasting)
	cracked.append({"at": p.pos, "radius": r, "by": slot})
	bursts.append({"at": p.pos, "radius": r, "kind": &"winter", "by": slot})


func _fade_pearl(slot: int) -> void:
	var p := players[slot]
	if p.shield_parts.has(&"pearl") and time >= p.pearl_until:
		if p.pearl_ends(time) and p.shield <= 0.0:
			_drop_shield(slot)


## What is left of a pearl stays until its own time is up.
func _drop_shield(slot: int) -> void:
	var p := players[slot]
	p.shield = minf(p.shield_parts.get(&"pearl", 0.0), p.shield)
	for from: StringName in p.shield_parts.keys():
		if from != &"pearl" or p.shield <= 0.0:
			p.shield_parts.erase(from)
	if p.shield_icy:
		p.shield_icy = false
		_crack(slot)


func _collect_deaths() -> void:
	var d := horde.deaths
	var i := -4
	var eruptions := 0
	while i + 4 < horde.deaths.size():  # what dies below can make others die, and lengthen the list
		i += 4
		d = horde.deaths
		kills += 1
		var killer := players[int(d[i + 3])]
		var type := int(d[i + 2])
		var by := int(d[i + 3])
		killer.kills += 1
		if type != EnemyTypes.BOSS:
			var where := Vector2(d[i], d[i + 1])
			felled(by, type, where)
			if killer.alive and killer.evolved(&"aura") and eruptions < 6 and where.distance_to(killer.pos) < float(Arsenal.stats(&"aura", 6)["size"]) * killer.area + 0.8:
				eruptions += 1
				blast(by, &"aura", where, 1.7, 34.0, 2.0)
				bursts.append({"at": where, "radius": 1.7, "kind": &"sun", "by": by})
			d = horde.deaths
		if type == EnemyTypes.BOSS:
			victory_at = time + Horde.BOSS_DEATH_TIME
			horde.scatter()
			shots.count = 0
			strikes.clear()
			Hazards.clear(self)
			closing = INF
			add_gold(120.0)
			news.append(&"boss_dead")
			drop_stones(Vector2(d[i], d[i + 1]), Stones.KING[level])
			continue
		var at := Vector2(d[i], d[i + 1])
		if horde.terrain.edge(at) > -1.0:       # whatever falls beyond the edge rolls back onto the map
			at = horde.terrain.keep(at, 1.0)
		gems.drop(at, EnemyTypes.XP[type])
		if type == EnemyTypes.BOMBER:
			_drop_keg(at, int(d[i + 3]))
		elif type >= EnemyTypes.ELITE:
			giants.clear()                  # those still alive simply wait a moment longer
			elites_done += 1
			if type == EnemyTypes.WARLORD and slayer != 0 and not lives(slayer):
				slayer = 0                      # his trial says the rest
			elif type == EnemyTypes.WARLORD:
				knights_done += 1
				news.append(&"warlord_dead")
				drop_stones(at, Stones.KNIGHT)
			elif stone_rng.randf() < Stones.LUCK[level]:
				drop_stones(at, 1)
		loot.from_enemy(self, type, at, killer)


## Stones for everybody, each his own. They are his at once: nobody has to walk there, and nobody can lose them any more.
func drop_stones(at: Vector2, amount: int) -> void:
	for slot in players.size():
		var p := players[slot]
		if p.gone:
			continue
		for n in amount:
			var id := Stones.draw(p, stone_rng)
			p.finds.append(id)
			stones_fell.append({"at": at, "id": id, "slot": slot})


## What a kill gives to whoever did it, beside what it drops. The king counts as many, see Boss._credit.
func felled(slot: int, type: int, where: Vector2) -> void:
	var killer := players[slot]
	Hero.of(killer.hero).on_kill(killer)
	if killer.alive:
		if killer.ranks.has(&"vampire"):
			killer.heal(0.35, &"vampire")
		Powers.on_kill(self, slot, type, where)


## Is the knight or executioner with this uid still standing?
func lives(foe: int) -> bool:
	var from := EnemyTypes.WARLORD * Horde.SEG
	for i in range(from, from + horde.count[EnemyTypes.WARLORD]):
		if horde.uid[i] == foe:
			return horde.state[i] == Horde.ALIVE
	return false


## The party levels as one: everybody always has the same XP and level, so all choose their cards at the same moment
## and nobody watches a friend think. Whatever gives XP must give the same to every player, even to one who is away.
func _add_xp(amount: int, worth := 1.0) -> void:
	if amount == 0 or victory_at < INF:
		return
	xp_bank += amount * worth / Party.pick(Party.XP_SHARE, party()) * wisdom()
	amount = int(xp_bank)
	xp_bank -= amount
	for p in players:
		p.xp += amount
	level_up()


## Extra experience of single players is split between all of them.
func wisdom() -> float:
	var sum := 0.0
	for p in players:
		sum += 0.0 if p.gone else p.wisdom
	return sum / party() if sum > 0.0 else 0.0


func _gain_level(p: PlayerState) -> void:
	p.level += 1
	p.pending_levels += 1
	p.gold += 2.0 * p.greed * Difficulty.GOLD[level]
	p.feast_left = 8.0
	if p.level == PlayerState.ULT_LEVEL:
		news.append(&"ult_unlocked")
	if p.alive:
		p.heal(PlayerState.LEVEL_HEAL, &"level")


func level_up() -> void:
	for p in players:
		while p.xp >= p.xp_needed():
			p.xp -= p.xp_needed()
			_gain_level(p)
	_offer_levels()


## Everyone waits while anybody still has something to pick. For someone who is away the cards are drawn at once,
## or the others would wait for all of them when he comes back.
func _offer_levels() -> void:
	var waiting := false
	for p in players:
		while p.gone and p.pending_levels + p.pending_chests + p.pending_runes > 0:
			if p.offers.is_empty():
				_roll(p)
			_take_card(p, offer_rng.randi() % p.offers.size())
		if p.pending_levels + p.pending_chests + p.pending_runes > 0:
			waiting = true
			if p.offers.is_empty():
				_roll(p)
	if waiting and phase == Phase.PLAYING:
		choice_left = Party.CHOICE_SECONDS
	if phase == Phase.PLAYING or phase == Phase.CHOOSING:
		phase = Phase.CHOOSING if waiting else Phase.PLAYING


## Has everybody the same level and as many cards to pick? Must be so whenever the cards come up.
func together() -> bool:
	var first: Array[int] = []
	for p in players:
		if p.gone:
			continue
		var now: Array[int] = [p.level, p.xp, p.pending_levels + p.pending_chests + p.pending_runes]
		if first.is_empty():
			first = now
		elif first != now:
			return false
	return true


func _roll(p: PlayerState, refused: Array[StringName] = []) -> void:
	if p.pending_runes > 0:
		p.offer_kind = &"rune"
		p.offers = Upgrades.roll_runes(p, offer_rng, OFFERS, players.size() > 1, refused)
	elif p.pending_chests > 0:
		p.offer_kind = &"chest"
		p.offers = Upgrades.roll_offers(p, offer_rng, OFFERS, true)
	else:
		p.offer_kind = &"level"
		p.offers = Upgrades.roll_offers(p, offer_rng, OFFERS, false, refused)


func _check_end() -> void:
	if victory_at == INF and players.all(func(p: PlayerState) -> bool: return not p.alive):
		phase = Phase.LOST
	elif time >= victory_at:
		phase = Phase.WON
