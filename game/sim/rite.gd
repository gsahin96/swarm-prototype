class_name Rite
extends RefCounted
## What a king demands between two phases, and now and then during one: everybody into his own square, share the burden, hide
## behind a pillar... Each works for one player as well as for five. Whoever fails pays with a large part of his health;
## when all goes well the king is stunned. Boss starts and ends it, RiteView and the Hud show it.

enum { SQUARES, COLOURS, SHARE, SPREAD, HIDE, ORBS, EYE, RUNES, SHELL, STILL, CHAINS }

const NAMES: Array[String] = ["MÜHÜR KARELERİ", "KENDİ RENGİN", "YÜKÜ PAYLAŞIN", "DAĞILIN", "SİPERE GİR", "RUHLARI YAKALA", "FIRTINANIN GÖZÜ", "SIRAYLA BAS", "KALKANI KIR", "KIPIRDAMA", "ZİNCİRİ KOPAR"]
const TEXTS: Array[String] = ["Her karede biri dursun, biri boş kalırsa herkes yanar", "Başının üstündeki renkte olan kareye gir, biri boş kalırsa herkes yanar", "Hepiniz altın çemberin içine girin", "Çemberini arkadaşlarından uzağa taşı, sonra içinden kaç",
		"Bir sütunun arkasına saklan, öfkesi seni bulmasın", "Krala varmadan ruhlara dokun", "Gezen çemberin içinde kal", "Taşlara 1'den başlayıp sırayla bas, yanlış taş baştan başlatır", "Süre bitmeden kalkanını parçala",
		"Göz açılınca olduğun yerde dur", "Zincirin öbür ucundan uzaklaş"]
## Said afterwards when it went wrong. %s: who it was; without one it was nobody in particular.
const WHY: Array[String] = ["Karelerin hepsi aynı anda dolu kalmadı", "%s kendi karesinde değildi", "%s altın çembere gelmedi", "%s bir çemberin içinde kaldı", "%s sütunun arkasında değildi", "Krala çok fazla ruh ulaştı", "Gezen çemberin dışında çok kalındı",
		"Taşlara sırayla basılmadı", "Kalkan zamanında kırılmadı", "%s göz açıkken kıpırdadı", "%s zincirini koparamadı"]
const WHY_ME: Array[String] = ["Karenin içinde yeterince durmadın", "Kendi kareni kaçırdın", "Altın çembere yetişemedin", "Çemberin içinde kaldın", "Sütunun arkasında değildin", "Krala çok fazla ruh ulaştı", "Çemberin dışında çok kaldın",
		"Taşlara sırayla basmadın", "Kalkan zamanında kırılmadı", "Göz açıkken kıpırdadın", "Zincirini koparamadın"]
## With nobody else around some of them read differently.
const ALONE: Dictionary[int, String] = {SQUARES: "Süre bitmeden karenin içinde dur", SHARE: "Altın çemberin içine gir, yükü karşıla", SPREAD: "Çemberin durunca içinden kaç"}
const ALONE_NAMES: Dictionary[int, String] = {SHARE: "YÜKÜ TAŞI", SPREAD: "ÇEMBERDEN KAÇ", SQUARES: "MÜHÜR KARESİ"}
const LASTS: Array[float] = [7.5, 8.5, 6.5, 5.5, 6.5, 13.0, 11.0, 12.0, 11.0, 8.6, 7.0]
const TILE := 1.7                   ## half the side of a square
const TILE_HOLD := 0.9              ## all of them taken for this long is enough
const SHARE_RADIUS := 3.8
const SPREAD_RADIUS := 4.8
const SPREAD_STOPS := 1.65          ## seconds before the end the circles stay where they are
const PILLAR := 1.5
const ORB_SPEED := 3.3
const ORB_TOUCH := 1.25
const EYE_RADIUS := 5.6
const EYE_GRACE := 2.4
const EYE_ALLOWS := 1.4             ## seconds outside, per player, all together
const RUNE := 1.8
const GAZES := 3
const GAZE_EVERY := 2.6             ## seconds between two looks
const GAZE_LASTS := 0.95
const GAZE_MERCY := 0.35            ## time to stop once the eye is open
const CHAIN_LENGTH := 13.0
const CHAIN_PAIR := 7.0             ## those further apart are chained to a post each: two who already stand apart would have nothing to do

var kind := SQUARES
var born := 0.0
var until := 0.0
var seat := Vector2.ZERO            ## where the king stands meanwhile
var places: Array[Vector2] = []     ## squares, pillars, runes, anchors, the one circle
var owners := PackedInt32Array()    ## whose place it is (colours), or the two ends of each chain: slot, slot or -1 - place
var movers: Array[Dictionary] = []  ## souls: at, was, from (when it sets out), done
var need := 1
var progress := 0.0
var goal := 1.0
var hold := 0.0
var missed := 0                     ## souls that reached him, blows that fell
var burnt := 0.0
var drift := Vector2.RIGHT
var caught := 0                     ## bit per player
var excused := 0                    ## bit per player: has been down meanwhile, nobody waits for him
var blame := 0                      ## bit per player: because of whom it failed


func _init(what := SQUARES, time := 0.0) -> void:
	kind = what
	born = time
	until = time + LASTS[what]


static func living(sim: RunSim) -> Array[int]:
	var out: Array[int] = []
	for slot in sim.players.size():
		if sim.players[slot].alive:
			out.append(slot)
	return out


func name(people: int) -> String:
	return ALONE_NAMES[kind] if people == 1 and ALONE_NAMES.has(kind) else NAMES[kind]


func text(people: int) -> String:
	return ALONE[kind] if people == 1 and ALONE.has(kind) else TEXTS[kind]


func left(time: float) -> float:
	return maxf(until - time, 0.0)


## Is this player's eye on the right thing? 0 to 1 for the bar on the screen.
func share() -> float:
	return clampf(progress / maxf(goal, 0.001), 0.0, 1.0)


func start(sim: RunSim, rng: RandomNumberGenerator, where: Vector2) -> void:
	seat = where
	var here := living(sim)
	need = maxi(here.size(), 1)
	until += 0.4 * (need - 1) - 0.5 * sim.level
	var turn := rng.randf() * TAU
	match kind:
		SQUARES:
			goal = need
			_around(sim, need, 12.5, turn)
		COLOURS:
			goal = need
			_around(sim, mini(need + 2, 7), 13.0, turn)
			for i in places.size():
				owners.append(-1)
			var free := range(places.size())
			for slot in here:
				var at := rng.randi() % free.size()
				owners[free[at]] = slot
				free.remove_at(at)
		SHARE: _around(sim, 1, 11.0, turn)
		SPREAD:
			for slot in here:
				places.append(sim.players[slot].pos)
				owners.append(slot)
		HIDE:
			var open := seat.length() < 3.0
			for n in 4:
				var a := turn + n * TAU / 4.0 if open else PI * (0.14 + 0.24 * n)
				places.append(sim.horde.terrain.keep(seat + Exact.from_angle(a) * (9.5 + 2.0 * (n % 2)), 5.5))
		ORBS:
			goal = 3 + need * 2
			for n in int(goal):
				var at := sim.horde.terrain.keep(Exact.from_angle(turn + n * 2.4) * 30.0, 0.8)
				if at.distance_to(seat) < 14.0:
					at = sim.horde.terrain.keep(-at, 0.8)
				movers.append({"at": at, "was": at, "from": born + 1.2 + n * (6.0 / goal), "done": false})
		EYE:
			places = [sim.horde.terrain.keep(sim.nearest_player(seat), EYE_RADIUS)]
			drift = Exact.from_angle(turn)
			goal = until - born
		RUNES:
			goal = 3 if need == 1 else 4
			_around(sim, int(goal), 12.0, turn)
			for n in places.size():                     # not one after the other around the ring
				var with := rng.randi() % places.size()
				var was := places[n]
				places[n] = places[with]
				places[with] = was
			for slot in sim.players.size():             # a stone that rises under somebody's feet does not count as a step
				if _on(sim.players[slot].pos, RUNE) >= 0:
					caught |= 1 << slot
		SHELL: goal = 1.0
		STILL: goal = GAZES
		CHAINS:
			var single := here.duplicate()
			while not single.is_empty():
				var one: int = single.pop_front()
				var with := -1
				for other: int in single:
					var far := sim.players[one].pos.distance_to(sim.players[other].pos)
					if far < CHAIN_PAIR and (with < 0 or far < sim.players[one].pos.distance_to(sim.players[with].pos)):
						with = other
				if with >= 0:
					single.erase(with)
					owners.append_array([one, with])
				else:
					places.append(sim.players[one].pos)
					owners.append_array([one, -places.size()])
			goal = owners.size() / 2


## Evenly around the middle, but not at the king's feet.
func _around(sim: RunSim, count: int, far: float, turn: float) -> void:
	for n in count:
		var at := sim.horde.terrain.keep(Exact.from_angle(turn + n * TAU / count) * far, 3.0)
		if at.distance_to(seat) < 6.0:
			at = seat + (Vector2.ZERO - seat).normalized() * 9.0 if seat.length() > 1.0 else at.normalized() * 9.0
		places.append(at)


## 0 = goes on, 1 = done, -1 = failed. Whoever pays, pays here.
func tick(sim: RunSim) -> int:
	var here := living(sim)
	if here.is_empty():
		return -1
	need = mini(need, here.size())
	for slot in sim.players.size():
		if not sim.players[slot].alive:
			excused |= 1 << slot
	var over := sim.time >= until
	match kind:
		SQUARES, COLOURS:
			progress = _covered(sim, here)
			hold = hold + RunSim.TICK if progress >= need else 0.0
			goal = need
			if hold >= TILE_HOLD or (over and progress >= need):      # everybody there when the time is up is enough
				return 1
			if over:
				if kind == COLOURS:
					for i in owners.size():
						if owners[i] >= 0 and sim.players[owners[i]].alive and not on_tile(sim.players[owners[i]].pos, places[i]):
							blame |= 1 << owners[i]
				_all(sim, here, 0.6)
				return -1
		SHARE:
			# Whoever comes carries his part and that of those who stay away; but staying away costs no less.
			var inside := here.filter(func(slot: int) -> bool: return sim.players[slot].pos.distance_to(places[0]) < SHARE_RADIUS)
			var away := here.filter(func(slot: int) -> bool: return not inside.has(slot) and excused & (1 << slot) == 0)
			progress = inside.size()
			goal = inside.size() + away.size()
			if over:
				sim.bursts.append({"at": places[0], "radius": SHARE_RADIUS, "kind": &"foe", "by": RunSim.FOE})
				for slot: int in away:
					blame |= 1 << slot
					_harm(sim, slot, 0.5)
				for slot: int in inside:
					_harm(sim, slot, minf(0.2 * goal / inside.size(), 0.45))
				return 1 if away.is_empty() and not inside.is_empty() else -1
		SPREAD:
			for i in owners.size():
				if sim.time < until - SPREAD_STOPS and sim.players[owners[i]].alive:
					places[i] = sim.players[owners[i]].pos
			if over:
				var clean := true
				for at in places:
					sim.bursts.append({"at": at, "radius": SPREAD_RADIUS, "kind": &"foe", "by": RunSim.FOE})
				for slot in here:
					for at in places:
						if sim.players[slot].pos.distance_to(at) < SPREAD_RADIUS:
							_harm(sim, slot, 0.5)
							blame |= 1 << slot
							clean = false
							break
				return 1 if clean else -1
		HIDE:
			progress = here.filter(func(slot: int) -> bool: return hidden(sim.players[slot].pos)).size()
			goal = here.size()
			if over:
				var clean := true
				for slot in here:
					if not hidden(sim.players[slot].pos):
						_harm(sim, slot, 0.65)
						if excused & (1 << slot) == 0:
							blame |= 1 << slot
							clean = false
				return 1 if clean else -1
		ORBS: return _souls(sim, here)
		EYE:
			progress = sim.time - born
			var next := places[0] + drift * RunSim.TICK * 2.3
			if sim.horde.terrain.edge(next) > -EYE_RADIUS:
				drift = Exact.turned((Vector2.ZERO - next).normalized(), 0.7 if int(sim.time) % 2 == 0 else -0.7)
			elif next.distance_to(seat) < 5.0 and (next - seat).dot(drift) < 0.0:          # around him, not over him
				var off := next - seat
				drift = Exact.turned(off.normalized() if off.length() > 0.1 else Vector2.DOWN, 0.9 if int(sim.time) % 2 == 0 else -0.9)
			places[0] = next if sim.horde.terrain.edge(next) <= -EYE_RADIUS + 0.5 else sim.horde.terrain.keep(next, EYE_RADIUS)
			if sim.time > born + EYE_GRACE:
				for slot in here:
					if sim.players[slot].pos.distance_to(places[0]) > EYE_RADIUS:
						burnt += RunSim.TICK
						sim.hurt_player(slot, sim.players[slot].max_hp * 0.08 * RunSim.TICK, true, &"rite")
			if over:
				return 1 if burnt < EYE_ALLOWS * here.size() else -1
		RUNES:
			for slot in here:
				var on := _on(sim.players[slot].pos, RUNE)
				if on < 0:
					caught &= ~(1 << slot)
				elif on == int(progress):
					progress += 1.0
					caught |= 1 << slot
					sim.bursts.append({"at": places[on], "radius": RUNE, "kind": &"holy", "by": RunSim.NOBODY})
				elif on > int(progress) and not caught & (1 << slot):
					caught |= 1 << slot
					progress = 0.0
					missed += 1
					_harm(sim, slot, 0.1)
			if progress >= goal:
				return 1
			if over:
				_all(sim, here, 0.55)
				return -1
		SHELL:
			progress = 1.0 - sim.horde.boss_guard / maxf(hold, 1.0)
			if sim.horde.boss_guard <= 0.0:
				return 1
			if over:
				sim.horde.boss_guard = 0.0
				_all(sim, here, 0.6)
				return -1
		STILL:
			var t := sim.time - born
			progress = floorf(t / GAZE_EVERY)
			if looking(sim.time):
				for slot in here:
					if sim.players[slot].moving and not caught & (1 << slot) and looking(sim.time - GAZE_MERCY):
						caught |= 1 << slot
						blame |= 1 << slot
						missed += 1
						_harm(sim, slot, 0.27)
						sim.zaps.append({"from": seat, "at": sim.players[slot].pos, "evolved": true, "by": RunSim.FOE})
			else:
				caught = 0
			if progress >= GAZES:                      # one slip of one of many is forgiven
				return 1 if missed * 3 <= here.size() else -1
		CHAINS:
			progress = 0.0
			for i in range(0, owners.size(), 2):
				if torn(i) or apart(sim, i) >= CHAIN_LENGTH or not sim.players[owners[i]].alive or (owners[i + 1] >= 0 and not sim.players[owners[i + 1]].alive):
					caught |= 1 << (i / 2)
					progress += 1.0
			if progress >= goal:
				return 1
			if over:
				for i in range(0, owners.size(), 2):
					if not torn(i):
						_harm(sim, owners[i], 0.5)
						blame |= 1 << owners[i]
						if owners[i + 1] >= 0:
							_harm(sim, owners[i + 1], 0.5)
							blame |= 1 << owners[i + 1]
				return -1
	return 0


## Souls come in from the edge. Each that arrives mends him and costs everybody a little.
func _souls(sim: RunSim, here: Array[int]) -> int:
	var open := 0
	for m in movers:
		m["was"] = m["at"]
		if m["done"]:
			continue
		open += 1
		if sim.time < float(m["from"]):
			continue
		var at: Vector2 = m["at"]
		at += (seat - at).normalized() * ORB_SPEED * RunSim.TICK
		m["at"] = at
		for slot in here:
			if not m["done"] and sim.players[slot].pos.distance_to(at) < ORB_TOUCH:
				m["done"] = true
				progress += 1.0
				sim.bursts.append({"at": at, "radius": 1.6, "kind": &"spirit", "by": RunSim.NOBODY})
		if not m["done"] and at.distance_to(seat) < 2.4:
			m["done"] = true
			missed += 1
			sim.horde.hp[Boss.INDEX] = minf(sim.horde.hp[Boss.INDEX] + sim.boss.max_hp * 0.012, sim.boss.max_hp)
			_all(sim, here, 0.1)
	if open > 0:
		return 0
	return 1 if int(progress) >= wanted() else -1


## Of the souls so many have to be caught; one in four may get away.
func wanted() -> int:
	return movers.size() - movers.size() / 4


## How many squares are taken; nobody counts for two.
func _covered(sim: RunSim, here: Array[int]) -> int:
	var sum := 0
	for i in places.size():
		if kind == COLOURS:
			if owners[i] >= 0 and sim.players[owners[i]].alive and on_tile(sim.players[owners[i]].pos, places[i]):
				sum += 1
		else:
			for slot in here:
				if on_tile(sim.players[slot].pos, places[i]):
					sum += 1
					break
	return sum


static func on_tile(at: Vector2, tile: Vector2) -> bool:
	return absf(at.x - tile.x) < TILE and absf(at.y - tile.y) < TILE


func _on(at: Vector2, radius: float) -> int:
	for i in places.size():
		if at.distance_to(places[i]) < radius:
			return i
	return -1


## Behind a pillar, seen from the king?
func hidden(at: Vector2) -> bool:
	for pillar in places:
		if at.distance_to(seat) > pillar.distance_to(seat) and pillar.distance_to(Geometry2D.get_closest_point_to_segment(pillar, seat, at)) < PILLAR + 0.15:
			return true
	return false


func looking(time: float) -> bool:
	var t := time - born
	return t < GAZE_EVERY * GAZES and fmod(t, GAZE_EVERY) > GAZE_EVERY - GAZE_LASTS


func torn(i: int) -> bool:
	return caught & (1 << (i / 2)) != 0


func apart(sim: RunSim, i: int) -> float:
	return sim.players[owners[i]].pos.distance_to(other_end(sim, i))


func other_end(sim: RunSim, i: int) -> Vector2:
	return sim.players[owners[i + 1]].pos if owners[i + 1] >= 0 else places[-1 - owners[i + 1]]


## Pillars stand in the way.
func block(at: Vector2) -> Vector2:
	if kind == HIDE:
		for pillar in places:
			var way := at - pillar
			if way.length() < PILLAR + PlayerState.RADIUS:
				return pillar + (way.normalized() if way.length() > 0.01 else Vector2.DOWN) * (PILLAR + PlayerState.RADIUS)
	return at


func _all(sim: RunSim, here: Array[int], part: float) -> void:
	for slot in here:
		_harm(sim, slot, part)


## A share of his full health; never all of it at one blow, however hard the run is.
func _harm(sim: RunSim, slot: int, part: float) -> void:
	var hard: float = Difficulty.DAMAGE[sim.level]
	sim.hurt_player(slot, sim.players[slot].max_hp * minf(part * hard, 0.9) / hard, true, &"rite")


# --- what to do about it ------------------------------------------------------------------------

## Where this player should go now, or INF if he may stay where he is. The arrow on the screen and the bots ask.
func goal_of(sim: RunSim, slot: int) -> Vector2:
	var me := sim.players[slot].pos
	match kind:
		SQUARES:
			var free := places.duplicate()
			var open := living(sim)
			while not open.is_empty() and not free.is_empty():      # whoever is closest to one takes it; everybody works it out the same way
				var who := 0
				var near := 0
				for n in open.size():
					for i in free.size():
						if sim.players[open[n]].pos.distance_to(free[i]) < sim.players[open[who]].pos.distance_to(free[near]):
							who = n
							near = i
				if open[who] == slot:
					return free[near]
				open.remove_at(who)
				free.remove_at(near)
		COLOURS:
			var mine := owners.find(slot)
			return places[mine] if mine >= 0 else Vector2.INF
		SHARE, EYE: return places[0]
		SPREAD:
			var away := Vector2.ZERO
			for i in places.size():
				if owners[i] != slot or sim.time >= until - SPREAD_STOPS:
					away += (me - places[i]).normalized() / maxf(me.distance_to(places[i]), 0.5) if me.distance_to(places[i]) > 0.05 else Exact.from_angle(slot * 1.3)
			return sim.horde.terrain.keep(me + away.normalized() * 6.0, 1.0) if away.length() > 0.02 else Vector2.INF
		HIDE:
			var best := Vector2.INF
			for pillar in places:
				var behind := pillar + (pillar - seat).normalized() * (PILLAR + 1.1)
				if me.distance_to(behind) < me.distance_to(best):
					best = behind
			return best
		ORBS:
			var best := Vector2.INF
			var worth := INF
			var n := 0
			for m in movers:
				if m["done"] or sim.time < float(m["from"]) - 1.0:
					continue
				n += 1
				var at: Vector2 = m["at"]
				var cost := me.distance_to(at) + at.distance_to(seat) * 0.5
				for other in living(sim):                # leave those to a friend who is closer
					if other != slot and sim.players[other].pos.distance_to(at) < me.distance_to(at) - 1.0:
						cost += 9.0
				if cost < worth:
					worth = cost
					best = at + (seat - at).normalized() * 0.8
			return best
		RUNES: return places[mini(int(progress), places.size() - 1)]
		CHAINS:
			for i in range(0, owners.size(), 2):
				if not torn(i) and (owners[i] == slot or owners[i + 1] == slot):
					var from := other_end(sim, i) if owners[i] == slot else sim.players[owners[i]].pos
					var best := me
					var worth := -INF
					for n in 12:                         # the nearest place far enough from there, and not through the king
						var at := sim.horde.terrain.keep(from + Exact.from_angle(n * TAU / 12.0) * (CHAIN_LENGTH + 1.5), 1.0)
						var value := minf(at.distance_to(from), CHAIN_LENGTH + 1.0) * 2.0 - me.distance_to(at) * 0.5
						if Geometry2D.get_closest_point_to_segment(seat, me, at).distance_to(seat) < 3.5:
							value -= 6.0
						if value > worth:
							worth = value
							best = at
					return best
	return Vector2.INF
