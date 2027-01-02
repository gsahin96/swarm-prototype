extends SceneTree
## A run somebody plays by hand, one order at a time: every hero of the party is led by whoever writes the orders, the
## small steps (dodging, when to press E) are the bot's. Started and spoken to by tests/play.sh.
## It stops whenever there is something to decide, tells what a player would see, and waits.
## Needs a window for "look"; without one everything else works.

const WAIT_MINUTES := 40.0          ## nobody has said anything for so long: leave
const TYPES: Array[String] = ["iskelet", "goblin", "dev", "barutçu", "kara büyücü", "SEÇKİN", "KARA ŞÖVALYE", "KRAL"]
const SIDES: Array[String] = ["doğu", "güneydoğu", "güney", "güneybatı", "batı", "kuzeybatı", "kuzey", "kuzeydoğu"]
## Happenings that are worth a decision at once.
const STOPS: Array[StringName] = [&"tower_boon", &"tower_task", &"tower_trial", &"quest_new", &"quest_done", &"trial_done", &"quest_failed", &"friend_down",
		&"warlord_here", &"warlord_dead", &"boss_here", &"seal_here", &"doom", &"flood", &"rite", &"rite_done", &"rite_failed", &"boss_angry", &"boss_furious", &"ult_unlocked", &"back_up", &"powder"]


## The bot with orders: it goes where it is told and is as brave as it is told.
class Led extends Bot:
	var order := "auto"             ## auto, go, hold, tower, chest, fountain, follow, seal, free
	var goal := Vector2.INF
	var friend := 0
	var ult := "auto"               ## auto, off, now
	var pressed := false
	var skill_on := true
	var wishes: Array[StringName] = []
	var by_hand := true             ## the cards
	var heeds := true               ## does what the king demands on its own; with rites=hand the one who plays must

	func decide(sim: RunSim, slot: int) -> PlayerCommand:
		var c := super(sim, slot)
		if not skill_on:
			c.cast = false
		if order == "still":
			c.move = Vector2.ZERO
			c.cast = false
			c.ultimate = false
			return c
		match ult:
			"off": c.ultimate = false
			"now":
				c.ultimate = true                # as soon as it is ready, once
				if sim.players[slot].ult_wait <= 0.0:
					pressed = true
				elif pressed:
					pressed = false
					ult = "off"
		return c

	func _errand(sim: RunSim, p: PlayerState) -> Vector2:
		errand_pull = 1.5
		var to := Vector2.INF
		match order:
			"auto": return super(sim, p)
			"free": return Vector2.INF
			"go", "hold": to = goal
			"tower": to = (_task(sim, p, sim.quest) if sim.quest.taken else sim.quest.tower) if sim.quest else Vector2.INF
			"chest": to = Bot._closest(p.pos, _lying(sim, [Loot.CHEST]))
			"loot": to = Bot._closest(p.pos, _lying(sim, [Loot.CHEST, Loot.POTION, Loot.MAGNET, Loot.FIRE, Loot.CRATE, Loot.SOUL, Loot.PURSE, Loot.FLOWER]))
			"powder": to = Vector2.ZERO if p.carrying != &"" else Bot._closest(p.pos, _lying(sim, [Loot.POWDER]))
			"fountain":
				var full: Array[Vector2] = []
				for i in sim.loot.wells.size():
					if sim.time >= sim.loot.fountains[i]:
						full.append(sim.loot.wells[i])
				to = Bot._closest(p.pos, full)
			"seal": to = sim.boss.seal if sim.boss else Vector2.INF
			"follow": to = sim.players[friend].pos
		if to == Vector2.INF:
			return super(sim, p) if order in ["tower", "chest", "loot", "seal", "powder"] else to
		errand_pull = 3.0
		return Vector2.INF if p.pos.distance_to(to) < (3.5 if order == "follow" else 0.9) else to

	func _obey(sim: RunSim, slot: int, c: PlayerCommand) -> void:
		if heeds:
			super(sim, slot, c)

	static func _lying(sim: RunSim, kinds: Array) -> Array[Vector2]:
		var out: Array[Vector2] = []
		for d in sim.loot.items:
			if int(d["kind"]) in kinds:
				out.append(d["at"])
		return out

	func like(sim: RunSim, slot: int) -> int:
		var offers := sim.players[slot].offers
		for id in wishes:
			if id in offers:
				return offers.find(id)
		return super(sim, slot)


var folder := ""
var sim: RunSim
var led: Array[Led] = []
var names: Array = []
var main: Node
var assist := 0.5
var pace := 15.0
var steady := false                 ## only cards and the end stop it
var told_until := 0.0
var events: Array[String] = []
var out := ""
var shots := 0
var lost := []                      ## per player: cause -> health, since the last report
var lost_all := []                  ## and over the whole run
var last_blows := []                ## per player: [time, cause, amount] of the last ones
var healed := PackedFloat32Array()
var lowest := PackedFloat32Array()
var still := PackedFloat32Array()   ## seconds on the way without getting closer
var beyond := PackedInt32Array()
var gap := PackedFloat32Array()
var minutes: Array[String] = []
var mark := 60.0
var quiet := 0.0                    ## seconds without an enemy within 12 m of anybody
var cards_seen := 0
var odd: Array[String] = []         ## what should never happen
var down_since := PackedFloat32Array()
var down_total := PackedFloat32Array()


func _initialize() -> void:
	var a := {}
	for one in OS.get_cmdline_user_args():
		a[one.get_slice("=", 0)] = one.get_slice("=", 1)
	folder = a["folder"]
	assist = float(a.get("assist", "0.5"))
	var heroes: Array[int] = []
	var perks := []
	for key: String in str(a["heroes"]).split("+"):
		heroes.append(maxi(HeroInfo.KEYS.find(key), 0))
	for i in heroes.size():
		names.append("%d %s" % [i + 1, HeroInfo.LIST[heroes[i]]["name"]])
		var ranks := []
		for perk in Perks.LIST:
			ranks.append([0, mini(perk["top"], 10) / 2, mini(perk["top"], 10)][int(a.get("smith", "1"))])
		var tiers := {}
		for id in Stones.KEYS:
			tiers[id] = int(a.get("stones", "0"))
		# builds=ruby.onyx.-/opal.pearl.garnet+...: three for E, three for R, hero by hero; without it what "Öner" would take.
		var carried := Stones.suggest(heroes[i], tiers)
		var said := str(a.get("builds", "")).split("+")
		if i < said.size() and said[i] != "":
			carried.fill(&"")
			for part in 2:
				var three := said[i].get_slice("/", part).split(".")
				for n in mini(three.size(), Stones.SLOTS):
					if StringName(three[n]) in carried:
						printerr("SCRIPT ERROR: a hero carries a stone once: " + three[n])
					elif StringName(three[n]) in Stones.KEYS:
						carried[part * Stones.SLOTS + n] = StringName(three[n])
					elif three[n] != "-":
						printerr("SCRIPT ERROR: no such stone: " + three[n])
		perks.append(Perks.pack(ranks, Array(Perks.LOCKS) if a.get("new", "0") == "0" else [], tiers, carried))
		led.append(Led.new(int(a["seed"]) + i * 101, 2.0))
		led[i].lag = float(a.get("lag", "0.35"))
		led[i].heeds = a.get("rites", "bot") != "hand"
		lost.append({})
		lost_all.append({})
		last_blows.append([])
	for list: PackedFloat32Array in [healed]:
		list.resize(heroes.size())
	healed.resize(heroes.size())
	lowest.resize(heroes.size())
	still.resize(heroes.size())
	beyond.resize(heroes.size())
	gap.resize(heroes.size())
	down_since.resize(heroes.size())
	down_total.resize(heroes.size())
	sim = RunSim.new(int(a["seed"]), heroes, perks, int(a.get("level", "0")), int(a.get("map", "0")))
	if int(a.get("boss", "0")) > 0:
		_to_king(int(a["boss"]))
	for p in sim.players:
		p.pickup *= 1.0 + assist
	_fresh()
	if DisplayServer.get_name() != "headless":
		# Another save, so that it knows nothing of whoever plays here: no name, no open room, no friends. And nobody is called.
		Progress.path = folder + "/nobody.cfg"
		main = load("res://main.tscn").instantiate()
		root.add_child(main)
		main.beacon.set_process(false)
		if main.sharing or main.link.hosting:
			printerr("SCRIPT ERROR: a room was opened")
			quit(1)
			return
		await process_frame
		main.set_physics_process(false)
		AudioServer.set_bus_mute(0, true)
		RenderingServer.render_loop_enabled = false
		Engine.max_fps = 20
	out = "Oyun başladı. " + str(Maps.LIST[sim.map]["name"]) + ", " + Difficulty.NAMES[sim.level] + ". " + str(Maps.LIST[sim.map]["text"]) + "\n"
	for i in heroes.size():
		out += "%s: %s\n" % [names[i], HeroInfo.LIST[heroes[i]]["passive"]]
		for id: StringName in [Arsenal.HERO_WEAPON[heroes[i]], Arsenal.HERO_SKILL[heroes[i]], Arsenal.HERO_ULT[heroes[i]]]:
			out += "   %s: %s\n" % [Arsenal.title(id, 1), Tip.total(Arsenal.words(id, 1), 1)]
		for line: Array in Traits.lines(heroes[i]):
			out += "   %s: %s\n" % ["artısı" if line[1] else "eksisi", line[0]]
		out += _stones(i)
	_tell()
	_listen()


func _listen() -> void:
	var idle := Time.get_ticks_msec()
	while true:
		var f := folder + "/order.txt"
		if FileAccess.file_exists(f):
			var said := FileAccess.get_file_as_string(f).strip_edges()
			DirAccess.remove_absolute(f)
			idle = Time.get_ticks_msec()
			if said == "quit":
				_answer("Kapandı.")
				quit()
				return
			await _obey(said)
			_tell()
		elif Time.get_ticks_msec() - idle > WAIT_MINUTES * 60000.0:
			quit()
			return
		else:
			OS.delay_msec(25)
			await process_frame


func _answer(text: String) -> void:
	var f := FileAccess.open(folder + "/answer.tmp", FileAccess.WRITE)
	f.store_string(text)
	f.close()
	DirAccess.rename_absolute(folder + "/answer.tmp", folder + "/answer.txt")


func _fresh() -> void:
	events.clear()
	for i in sim.players.size():
		lost[i] = {}
		healed[i] = 0.0
		lowest[i] = sim.players[i].hp
	told_until = sim.time


# --- orders -------------------------------------------------------------------------------------

func _obey(said: String) -> void:
	out = ""
	var seconds := pace
	var look := 0
	var go := true
	steady = false
	for part in said.split(";", false):
		var w := Array(part.strip_edges().split(" ", false))
		if w.is_empty():
			continue
		var verb: String = w.pop_front()
		if verb.is_valid_int() and w.all(func(n: String) -> bool: return n.is_valid_int()):          # just the cards
			w.push_front(verb)
			verb = "cards"
		match verb:
			"cards":
				var pick := 0
				for i in sim.players.size():
					if sim.players[i].offers.is_empty() or not led[i].by_hand:
						continue
					var n := int(w[pick]) if pick < w.size() else 0
					pick += 1
					var before := sim.players[i].offers.duplicate()
					if n <= 0:
						sim.choose(i, led[i].like(sim, i))
					else:
						sim.choose(i, n - 1)
					if n > 0 and n < RunSim.REROLL and sim.players[i].offers == before and not before.is_empty():
						out += "! %s için %d numaralı kart olmadı\n" % [names[i], n]
			"run", "through":
				seconds = float(w[0]) if not w.is_empty() else pace
				steady = verb == "through"
			"pace": pace = float(w[0])
			"stay": go = false
			"look": look = clampi(int(w[0]), 1, led.size()) if not w.is_empty() else 1
			"info": out += _info(w)
			_:
				out += _lead(verb, w)
	if look > 0:
		await _picture(look - 1)
		return
	if go and not out.begins_with("?"):
		_run(seconds)


## "2 go 10 -5", "all follow 1", "1 brave", "3 ult off", "all wish axes might", "2 cards auto"
func _lead(who: String, w: Array) -> String:
	var slots: Array = range(led.size()) if who == "all" else [int(who) - 1]
	if slots[0] < 0 or slots[0] >= led.size() or w.is_empty():
		return "? anlaşılmadı: %s %s\n" % [who, " ".join(w)]
	for i: int in slots:
		var b := led[i]
		match str(w[0]):
			"go", "hold":
				if w.size() < 3:
					return "? go <x> <z>\n"
				b.order = w[0]
				b.goal = Vector2(float(w[1]), float(w[2]))
			"auto", "free", "tower", "chest", "loot", "fountain", "seal", "powder", "still": b.order = w[0]
			"rites": b.heeds = w.size() > 1 and w[1] == "bot"
			"follow":
				b.order = "follow"
				b.friend = clampi(int(w[1]) - 1, 0, led.size() - 1) if w.size() > 1 else 0
				if b.friend == i:
					b.order = "auto"
			"brave": b.nerve = 0.45
			"normal": b.nerve = 1.0
			"careful": b.nerve = 1.9
			"ult": b.ult = w[1] if w.size() > 1 else "now"
			"skill": b.skill_on = w.size() < 2 or w[1] != "off"
			"wish":
				b.wishes.clear()
				for id: String in w.slice(1):
					if not Arsenal.LIST.has(StringName(id)):
						return "? böyle bir kart yok: %s\n" % id
					b.wishes.append(StringName(id))
			"cards": b.by_hand = w.size() < 2 or w[1] != "auto"
			_: return "? anlaşılmadı: %s\n" % w[0]
	return ""


func _run(seconds: float) -> void:
	_fresh()
	var end := sim.time + seconds
	while sim.time < end:
		if sim.phase == RunSim.Phase.CHOOSING:
			if _ask():
				return
			continue
		if sim.phase != RunSim.Phase.PLAYING:
			return
		if _step():
			return


## Cards: those of the bots are taken, true when somebody has to think.
func _ask() -> bool:
	var need := false
	for i in led.size():
		if sim.players[i].offers.is_empty():
			continue
		if led[i].by_hand:
			need = true
		else:
			led[i].choose(sim, i)
	return need


## One tick. True when something happened that deserves a decision.
func _step() -> bool:
	var c: Array[PlayerCommand] = []
	var before := PackedFloat32Array()
	for i in led.size():
		c.append(led[i].decide(sim, i) if sim.players[i].alive else PlayerCommand.new())
		before.append(sim.players[i].hp)
	sim.tick(c)
	var stop := false
	for i in led.size():
		var p := sim.players[i]
		if sim.hurt[i] > 0.0:
			var why := _cause(i)
			lost[i][why] = lost[i].get(why, 0.0) + sim.hurt[i]
			lost_all[i][why] = lost_all[i].get(why, 0.0) + sim.hurt[i]
			last_blows[i].append([sim.time, why, sim.hurt[i]])
			if last_blows[i].size() > 40:
				last_blows[i].pop_front()
			if p.alive:
				p.heal(sim.hurt[i] * assist, &"assist")
		healed[i] += maxf(p.hp - before[i] + sim.hurt[i], 0.0)
		lowest[i] = minf(lowest[i], p.hp)
		if not p.alive:
			if down_since[i] == 0.0:
				down_since[i] = sim.time
				events.append("%s DÜŞTÜ (%s), son 3 saniyede: %s" % [names[i], _place(p.pos), _blows(i, 3.0)])
			down_total[i] += RunSim.TICK
		elif down_since[i] > 0.0:
			events.append("%s kalktı, %.0f sn yerde kaldı" % [names[i], sim.time - down_since[i]])
			down_since[i] = 0.0
		beyond[i] = beyond[i] + 1 if sim.horde.terrain.edge(p.pos) > 0.3 and p.dash_left <= 0.0 and p.alive else 0      # a leap may end there, he is led back at once
		if beyond[i] > 60 or is_nan(p.hp):
			_odd("%s haritanın dışında ya da canı sayı değil" % names[i])
		if p.hp > p.max_hp + 0.01 or p.area > 4.0 or p.lasting > 4.0:
			_odd("%s garip sayılar: can %.1f/%.1f alan %.2f süre %.2f E %.1f R %.1f" % [names[i], p.hp, p.max_hp, p.area, p.lasting, p.skill_wait, p.ult_wait])
		if p.alive and led[i].order == "go" and led[i].goal.distance_to(p.pos) < 1.2:
			led[i].order = "auto"
			events.append("%s hedefine vardı" % names[i])
	if not sim.together():
		_odd("seviyeler kaydı")
	var close := false
	for p in sim.players:
		if p.alive and sim.horde.nearest(p.pos, 12.0) >= 0:
			close = true
			break
	quiet += 0.0 if close else RunSim.TICK
	for n in sim.news:
		var words := _news(n)
		if words != "" and not words in events:
			events.append(words)
		stop = stop or n in STOPS
	if sim.time >= mark:
		var line := "%d:00 seviye %d, sürü %d, öldürülen %d |" % [int(mark / 60.0), sim.players[0].level, sim.horde.alive, sim.kills]
		for i in led.size():
			line += " %s %d/%d" % [names[i], sim.players[i].hp, sim.players[i].max_hp]
		minutes.append(line)
		mark += 60.0
	return (stop and not steady) or sim.phase in [RunSim.Phase.LOST, RunSim.Phase.WON]


func _odd(what: String) -> void:
	if odd.size() < 20 and (odd.is_empty() or not odd[-1].ends_with(what)):
		odd.append("%s %s" % [Hud.clock(sim.time), what])


func _to_king(to: int) -> void:
	sim.time = Waves.RUN_SECONDS
	while sim.players[0].level < to:
		sim._add_xp(sim.players[0].xp_needed())
		while sim.phase == RunSim.Phase.CHOOSING:
			for i in led.size():
				if not sim.players[i].offers.is_empty():
					led[i].choose(sim, i)
		if sim.players[0].level % 5 == 0 and sim.players.any(func(p: PlayerState) -> bool: return Upgrades.due(p)):
			for p in sim.players:            # a chest is always everybody's
				p.pending_chests += 1
	sim.news.clear()
	for p in sim.players:
		p.hp = p.max_hp
	mark = INF


# --- what a player would see --------------------------------------------------------------------

func _cause(slot: int) -> String:
	var who := ""
	for k in range(0, sim.horde.attacks.size(), 2):
		if sim.horde.attacks[k] == slot:
			who = TYPES[sim.horde.attacks[k + 1]]
	for s in sim.landed:
		if Boss.covers(s, sim.players[slot].pos, 0.8):
			return "yerdeki uyarı (%s)" % ("kral" if s["boss"] else ("fıçı" if float(s["friendly"]) > 0.0 else "dev"))
	if who != "":
		return who
	if sim.quest and sim.quest.taken and sim.quest.kind in [Quest.CHAIN, Quest.WAVE]:
		return "sınama"
	if sim.news.has(&"rite_failed"):
		return "yapılmayan şart"
	var at := sim.players[slot].pos
	if sim.boss:
		for h in sim.hoops:
			if absf(at.distance_to(h["at"]) - float(h["r"])) < 1.2:
				return "halka"
		for b in sim.beams:
			var way: Vector2 = at - (b["at"] as Vector2)
			var dir := Vector2.from_angle(b["angle"])
			if sim.time >= float(b["from"]) and way.dot(dir) > 0.0 and absf(way.cross(dir)) < float(b["half"]) + 1.0:
				return "ışın"
		for q in sim.pools:
			if at.distance_to(q["at"]) < float(q["radius"]) + 0.8:
				return "gölet ya da testere"
		if at.length() > sim.closing - 0.5:
			return "kapanan alev"
	return "mermi ya da diğer"


func _blows(slot: int, seconds: float) -> String:
	var sums := {}
	for b: Array in last_blows[slot]:
		if sim.time - float(b[0]) <= seconds:
			sums[b[1]] = sums.get(b[1], 0.0) + b[2]
	return _sums(sums)


func _sums(d: Dictionary) -> String:
	var keys := d.keys()
	keys.sort_custom(func(x: String, y: String) -> bool: return d[x] > d[y])
	return ", ".join(keys.map(func(k: String) -> String: return "%s %d" % [k, roundi(d[k])])) if not d.is_empty() else "-"


func _news(n: StringName) -> String:
	var head := Hud.clock(sim.time) + " "
	if n == &"boon":
		return ""
	if n == &"quest_new" and sim.quest:
		return head + "%s: %s" % [Quest.NAMES[sim.quest.kind], Quest.TEXTS[sim.quest.kind]]
	if n in Hud.NEWS:
		return head + str(Hud.NEWS[n][0]).replace("%w", str(Waves.number(sim.time))).replace("%s", Maps.LIST[sim.map]["boss"]).replace("%p", Maps.LIST[sim.map]["pack"]) + (". " + str(Hud.NEWS[n][1]).replace("%k", Kings.of(sim.map)["place"]) if Hud.NEWS[n][1] != "" else "")
	if n in [&"ult_unlocked", &"reborn", &"boss_here"]:
		return head + {&"ult_unlocked": "R yeteneği açıldı", &"reborn": "Anka tüyü birini diriltti", &"boss_here": "KRAL GELDİ"}[n]
	return ""


func _place(at: Vector2) -> String:
	return "(%d, %d)" % [roundi(at.x), roundi(at.y)]


func _way(from: Vector2, to: Vector2) -> String:
	return "%d m %s" % [roundi(from.distance_to(to)), SIDES[posmod(roundi((to - from).angle() / (TAU / 8.0)), 8)]]


func _tell() -> void:
	var t := out
	out = ""
	if sim.phase in [RunSim.Phase.LOST, RunSim.Phase.WON]:
		_answer(t + _end())
		return
	t += "=== %s  seviye %d  sürü %d  öldürülen %d ===\n" % [Hud.clock(sim.time), sim.players[0].level, sim.horde.alive, sim.kills]
	for e in events:
		t += "* %s\n" % e
	for i in led.size():
		var p := sim.players[i]
		var b := led[i]
		if not p.alive:
			t += "%s YERDE %s, yardımsız %d sn sonra kalkar\n" % [names[i], _place(p.pos), ceili(p.returns_in)]
			continue
		t += "%s can %d/%d (en az %d)%s | kaybı: %s; geri %d | 8 m içinde %d düşman | E %s R %s | %s%s | emir %s%s\n" % [names[i], p.hp, p.max_hp, lowest[i],
				" kalkan %d" % p.shield if p.shield > 0.0 else "", _sums(lost[i]), healed[i], sim.horde.within(p.pos, 8.0).size(),
				"hazır" if p.skill_wait <= 0.0 else "%.0f sn" % p.skill_wait, ("hazır" if p.ult_wait <= 0.0 else "%.0f sn" % p.ult_wait) if p.level >= PlayerState.ULT_LEVEL else "kilitli",
				_place(p.pos), ", destek: " + str(Boons.LIST[p.boon]["name"]) if p.boon != &"" else "", b.order, "" if is_equal_approx(b.nerve, 1.0) else (" cesur" if b.nerve < 1.0 else " temkinli")]
	t += _around()
	if sim.phase == RunSim.Phase.CHOOSING:
		cards_seen += 1
		t += _cards()
	_answer(t)


func _around() -> String:
	var t := ""
	var from := Vector2.ZERO
	var who := 0
	for i in led.size():
		if sim.players[i].alive:
			from = sim.players[i].pos
			who = i
			break
	var parts: Array[String] = []
	if sim.quest:
		var q := sim.quest
		if q.taken:
			parts.append("GÖREV %s: %d/%d, %d sn kaldı, hedef %s" % [Quest.NAMES[q.kind], q.progress, q.goal, q.until - sim.time, _way(from, q.target()) if q.target() != Vector2.INF else "-"])
		else:
			parts.append("KULE (%s) %s %s, %d sn sonra yıkılır" % [["mavi, Komutan", "sarı, Bilge", "mor, Lanet"][q.family], _place(q.tower), _way(from, q.tower), q.until - sim.time])
	for type: int in [EnemyTypes.ELITE, EnemyTypes.WARLORD, EnemyTypes.BOSS]:
		for i in range(type * Horde.SEG, type * Horde.SEG + sim.horde.count[type]):
			if sim.horde.state[i] == Horde.ALIVE:
				var full := sim.boss.max_hp if type == EnemyTypes.BOSS and sim.boss else ((sim.slayer_health if sim.horde.uid[i] == sim.slayer else sim.warlord_health) if type == EnemyTypes.WARLORD else 0.0)
				parts.append("%s %s%s" % ["Cellat" if sim.horde.uid[i] == sim.slayer else TYPES[type], _way(from, Vector2(sim.horde.px[i], sim.horde.pz[i])), " canı %%%d" % roundi(100.0 * sim.horde.hp[i] / full) if full > 0.0 else ""])
	if sim.boss:
		parts.append("kral %d sn'dir burada%s%s" % [sim.time - sim.boss.born, ", ÇILDIRDI" if sim.boss.enraged else "", ", MÜHÜR " + _place(sim.boss.seal) if sim.boss.seal != Vector2.INF else ""])
	for kind: int in [Loot.CHEST, Loot.POTION, Loot.MAGNET, Loot.FIRE, Loot.POWDER]:
		var lying := Led._lying(sim, [kind])
		if not lying.is_empty():
			parts.append("%s %d tane, yakını %s" % [{Loot.CHEST: "sandık", Loot.POTION: "iksir", Loot.MAGNET: "mıknatıs", Loot.FIRE: "ejder ateşi", Loot.POWDER: "barut fıçısı"}[kind], lying.size(), _way(from, Bot._closest(from, lying))])
	var full := []
	for i in sim.loot.wells.size():
		if sim.time >= sim.loot.fountains[i]:
			full.append(_place(sim.loot.wells[i]))
	parts.append("dolu çeşmeler " + (" ".join(full) if not full.is_empty() else "yok"))
	for i in sim.structure.spots().size():
		parts.append("haritanın yapısı %s %s" % [_place(sim.structure.spots()[i]), "hazır" if sim.time >= sim.structure.ready_at[i] else "%d sn sonra" % (sim.structure.ready_at[i] - sim.time)])
	if sim.closing != INF:
		parts.append("alev çemberi kapanıyor, ortadan %d m'den uzağı yakar" % sim.closing)
	if sim.boss and sim.boss.rite:
		parts.append(_rite(sim.boss.rite))
	t += "ÇEVRE (%s için): %s\n" % [names[who], "; ".join(parts)]
	return t


## What the king demands, as it stands on the floor and over the heads.
func _rite(r: Rite) -> String:
	var seen: Array[String] = []
	for i in r.places.size():
		var line := _place(r.places[i])
		match r.kind:
			Rite.RUNES: line = "%d. taş %s%s" % [i + 1, line, " (basıldı)" if i < int(r.progress) else ""]
			Rite.COLOURS: line = "%s %s" % [line, "%s rengi" % names[r.owners[i]] if r.owners[i] >= 0 else "kimsenin rengi değil"]
			Rite.SPREAD: line = "%s çemberi %s" % [names[r.owners[i]], line]
		seen.append(line)
	if r.kind == Rite.CHAINS:
		seen.clear()
		for i in range(0, r.owners.size(), 2):
			seen.append("%s ile %s arasında zincir%s" % [names[r.owners[i]] if r.owners[i] >= 0 else "?", names[r.owners[i + 1]] if r.owners[i + 1] >= 0 else "direk " + _place(r.other_end(sim, i)), " (koptu)" if r.torn(i) else ""])
	for m in r.movers:
		if not m["done"] and sim.time >= float(m["from"]):
			seen.append("ruh " + _place(m["at"]))
	if r.kind == Rite.STILL:
		var t := fmod(sim.time - r.born, Rite.GAZE_EVERY)
		seen.append("göz %s" % ("AÇIK, kıpırdama" if r.looking(sim.time) else "%.1f sn sonra açılır" % (Rite.GAZE_EVERY - Rite.GAZE_LASTS - t)))
	return "KRALIN ŞARTI: %s (%s), %.1f sn kaldı, kral %s | %s" % [Rite.NAMES[r.kind], r.text(sim.party()), r.left(sim.time), _place(r.seat), "; ".join(seen)]


func _cards() -> String:
	var t := "KARTLAR (sırayla numara yaz; 4 = zar):\n"
	for i in led.size():
		var p := sim.players[i]
		if p.offers.is_empty() or not led[i].by_hand:
			continue
		t += "%s [%s] zar %d | %s\n" % [names[i], {&"level": "Seviye", &"chest": "Sandık", &"rune": "Kadim Güç"}.get(p.offer_kind, "?"), p.rerolls, _build(p)]
		for n in p.offers.size():
			t += "   %d) %s\n" % [n + 1, _card(p, p.offers[n])]
	return t


## The same words as on the card.
func _card(p: PlayerState, id: StringName) -> String:
	var rank := p.rank(id)
	var kind := Arsenal.kind(id)
	var evolves := rank == Arsenal.TOP and Arsenal.top(id) == Arsenal.EVOLVED
	var t := "%s [%s, %s]" % [Arsenal.title(id, rank + 1), id, Tip.KINDS[kind]]
	if evolves:
		t += " EVRİM"
	elif kind < Arsenal.Kind.RUNE:
		t += " YENİ" if rank == 0 else " %d→%d" % [rank, rank + 1]
	var steps := Arsenal.changes(id, rank)
	t += ": " + (Arsenal.words(id, rank + 1) if rank == 0 or evolves or steps.is_empty() else ", ".join(steps.map(func(c: Array) -> String: return "%s %s→%s" % c)))
	if kind == Arsenal.Kind.WEAPON and Arsenal.LIST[id].has("pair") and not evolves:
		t += " (evrim için: %s)" % Arsenal.title(Arsenal.LIST[id]["pair"], 1)
	return t


func _build(p: PlayerState) -> String:
	var all := p.weapons.map(func(id: StringName) -> String: return "%s%d" % [id, p.rank(id)])
	all.append_array([Arsenal.HERO_SKILL[p.hero], Arsenal.HERO_ULT[p.hero]].map(func(id: StringName) -> String: return "%s%d" % [id, p.rank(id)]))
	all.append("+")
	all.append_array(p.passives.map(func(id: StringName) -> String: return "%s%d" % [id, p.rank(id)]))
	for id: StringName in p.ranks:
		if Arsenal.kind(id) == Arsenal.Kind.RUNE:
			all.append("*" + id)
	if Upgrades.due(p):
		all.append("(EVRİM HAZIR, sandık al)")
	return " ".join(all)


func _info(w: Array) -> String:
	var t := ""
	for id: String in w:
		if Arsenal.LIST.has(StringName(id)):
			t += "%s: %s" % [Arsenal.title(StringName(id), 1), Arsenal.words(StringName(id), 1)]
			if Arsenal.LIST[StringName(id)].has("evo_text"):
				t += " | evrimi %s: %s" % [Arsenal.title(StringName(id), 6), Arsenal.words(StringName(id), 6)]
			if Arsenal.LIST[StringName(id)].has("pair"):
				t += " | eşi " + Arsenal.title(Arsenal.LIST[StringName(id)]["pair"], 1)
			t += "\n"
	if w.is_empty():
		for i in led.size():
			t += "%s: %s\n%s" % [names[i], _build(sim.players[i]), _stones(i)]
		t += "seçim ekranı %d kez, kimsenin yakınında düşman olmayan süre %.0f sn\n" % [cards_seen, quiet]
	return t


## What he carries in E and R and what it says there, and what it has given so far.
func _stones(i: int) -> String:
	var p := sim.players[i]
	var t := ""
	for n in p.sockets.size():
		var id := p.sockets[n]
		if id == &"":
			continue
		var part := Stones.E if n < Stones.SLOTS else Stones.R
		t += "   taş %s %s %d: %s" % ["ER"[part - 1], Arsenal.title(id, 1), p.tiers[n], Stones.says(id, part, p.tiers[n], p.hero, p.level, p.area, p.lasting)]
		var but := Stones.why_not(p.hero, part, id)
		t += (". " + but if but != "" else "") + " | %s: %s%s\n" % [Stones.MEASURE[id][0] if Stones.MEASURE.has(id) else "Verdiği hasar", roundi(Sockets.gave(sim, i, id)), Stones.MEASURE[id][1] if Stones.MEASURE.has(id) else ""]
	if not p.finds.is_empty():
		t += "   bulduğu taşlar: %s\n" % ", ".join(p.finds.map(func(id: StringName) -> String: return Arsenal.title(id, 1)))
	return t


func _end() -> String:
	var t := "=== TUR BİTTİ: %s, %s, seviye %d, öldürülen %d ===\n" % ["ZAFER" if sim.phase == RunSim.Phase.WON else "YENİLGİ", Hud.clock(sim.time), sim.players[0].level, sim.kills]
	for e in events:
		t += "* %s\n" % e
	if sim.boss:
		t += "Kral %d sn yaşadı, kalan canı %%%d\n" % [sim.time - sim.boss.born, 0 if sim.phase == RunSim.Phase.WON else roundi(100.0 * sim.horde.hp[Boss.INDEX] / sim.boss.max_hp)]
	t += "Görev %d, sınama %d, destek %d, seçkin %d, mühür %d; çıkan kule %d\n" % [sim.tasks_done, sim.trials_done, sim.boons_done, sim.elites_done, sim.seals_done, sim.next_quest]
	t += "Seçim ekranı %d kez, kimsenin yakınında düşman olmayan süre %.0f sn\n" % [cards_seen, quiet]
	for m in minutes:
		t += "  %s\n" % m
	for i in led.size():
		var p := sim.players[i]
		var all := Report.total(sim, i)
		t += "%s: öldürdüğü %d, düştü %d kez (%.0f sn yerde), altın %d\n  kurulum %s\n" % [names[i], p.kills, p.downs, down_total[i], p.gold, _build(p)]
		t += "  hasar %d: %s\n" % [all, ", ".join(Report.sources(sim, i).slice(0, 8).map(func(s: Array) -> String: return "%s %s" % [Arsenal.title(s[1], p.rank(s[1])), Report.percent(s[0] / maxf(all, 1.0))]))]
		t += "  ona vuranlar: %s\n" % _sums(lost_all[i])
		t += "  iyileşme %d: %s\n  korunma %d: %s\n" % [Report.care_total(p.healed), _book(p.healed), Report.care_total(p.warded), _book(p.warded)]
		t += _stones(i)
	t += "OLMAMASI GEREKENLER: %s\n" % ("; ".join(odd) if not odd.is_empty() else "yok")
	t += "(look 1 sonuç ekranını çizer, quit kapatır)\n"
	return t


func _book(book: Dictionary) -> String:
	var all: Array = Report.care(book)
	return ", ".join(all.slice(0, 7).map(func(s: Array) -> String: return "%s %d" % [s[1], roundi(s[0])]))


# --- pictures -----------------------------------------------------------------------------------

## Draws the game as this player would see it. Almost a second passes, so that everything moves.
func _picture(slot: int) -> void:
	if main == null:
		out += "? penceresiz açıldı, resim yok\n"
		return
	RenderingServer.render_loop_enabled = true
	Engine.max_fps = 60
	shots += 1
	var file := "%s/look_%02d.png" % [folder, shots]
	main.sim = sim
	if sim.phase in [RunSim.Phase.LOST, RunSim.Phase.WON]:
		main._hide_run()
		main.room.show_report(sim, slot, names, [] as Array[Dictionary])
		main._update_room()
	else:
		_fresh()
		main._show_run(names)
		main.seat = slot
		main.view.local_slot = slot
		main.hud.slot = slot
		main.hud.shown_hp = sim.players[slot].hp
		main.team.slot = slot
		for n in 50:
			if sim.phase != RunSim.Phase.PLAYING:
				break
			_step()
			main._after_tick()
			await process_frame
		if sim.phase == RunSim.Phase.CHOOSING:
			main._phase_shown = RunSim.Phase.PLAYING
			main._after_tick()
	for n in 50:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(file)
	out += "RESİM: %s (%s gözünden)\n" % [file, names[slot]]
	RenderingServer.render_loop_enabled = false
	Engine.max_fps = 20
