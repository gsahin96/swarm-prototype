class_name Progress
extends RefCounted
## What stays between runs: gold, the blacksmith's upgrades, objectives and all they opened. Saved on this computer.

## `stat` is worked out by measure(), `need` is how much of it. `open` = what it unlocks (see Perks.LOCKS), else gold only.
const DEEDS: Array[Dictionary] = [
	{"id": "rank2", "name": "Kılıç Andı", "text": "Bir silahı 2. kademeye çıkar", "stat": "best_rank", "need": 2, "gold": 20, "open": &"hero2"},
	{"id": "rank4", "name": "İnanç Yolu", "text": "Bir silahı 4. kademeye çıkar", "stat": "best_rank", "need": 4, "gold": 40, "open": &"hero3"},
	{"id": "rank5", "name": "Ustalık", "text": "Bir silahı 5. kademeye çıkar", "stat": "best_rank", "need": 5, "gold": 40, "open": &"crescent"},
	{"id": "minutes5", "name": "Ayakta Kal", "text": "5 dakika dayan", "stat": "minutes", "need": 5, "gold": 60, "open": &"boomerang"},
	{"id": "task1", "name": "Görev Adamı", "text": "Bilgenin bir görevini tamamla", "stat": "tasks", "need": 1, "gold": 60, "open": &"trail"},
	{"id": "chests3", "name": "Hazine Avcısı", "text": "Bir turda 3 sandık aç", "stat": "chests", "need": 3, "gold": 60, "open": &"vortex"},
	{"id": "passives3", "name": "Çok Yönlü", "text": "Bir turda 3 farklı pasif al", "stat": "passives", "need": 3, "gold": 40, "open": &"wisdom"},
	{"id": "level20", "name": "Usta Savaşçı", "text": "20. seviyeye ulaş", "stat": "level", "need": 20, "gold": 80, "open": &"golem"},
	{"id": "evolve1", "name": "İlk Evrim", "text": "Bir silahı ya da yeteneği evrimleştir", "stat": "evolutions", "need": 1, "gold": 100, "open": &"breath"},
	{"id": "kills1500", "name": "Orakçı", "text": "Bir turda 1500 düşman öldür", "stat": "kills", "need": 1500, "gold": 80, "open": &"bouncer"},
	{"id": "trial1", "name": "Lanete Karşı", "text": "Bir sınamayı geç", "stat": "trials", "need": 1, "gold": 100, "open": &"icearmor"},
	{"id": "boons2", "name": "Komutanın Dostu", "text": "Bir turda 2 komutan desteği al", "stat": "boons", "need": 2, "gold": 80, "open": &"fairy"},
	{"id": "passives4", "name": "Dolu Heybe", "text": "Bir turda 4 farklı pasif al", "stat": "passives", "need": 4, "gold": 100, "open": &"slot5"},
	{"id": "knight", "name": "Kara Zırh", "text": "Kara Şövalye'yi devir", "stat": "knights", "need": 1, "gold": 120, "open": &"cavalry"},
	{"id": "minutes10", "name": "Son Çan", "text": "Kralın gelişini gör", "stat": "minutes", "need": 10, "gold": 150, "open": &"bell"},
	{"id": "win0", "name": "Kral Katili", "text": "Kadim Avlu'da kazan", "stat": "win0", "need": 1, "gold": 300, "open": &"slot6"},
	{"id": "win1", "name": "Çölün Fatihi", "text": "Kızıl Çöl'de kazan", "stat": "win1", "need": 1, "gold": 350, "open": &"hero5"},
	{"id": "win2", "name": "Kışın Sonu", "text": "Buz Mahzeni'nde kazan", "stat": "win2", "need": 1, "gold": 400, "open": &"hero6"},
	{"id": "win3", "name": "Ejder Avcısı", "text": "Kül Kalesi'nde kazan", "stat": "win3", "need": 1, "gold": 500, "open": &"hero9"},
	{"id": "hard1", "name": "Fırtına Çağrısı", "text": "Zor'da Kızıl Çöl'de kazan", "stat": "hard1", "need": 1, "gold": 400, "open": &"hero7"},
	{"id": "elites25", "name": "Gölge Avı", "text": "Zor'da toplam 25 seçkin devir", "stat": "hard_elites", "need": 25, "gold": 300, "open": &"hero4"},
	{"id": "trials20", "name": "Ormanın Sınavı", "text": "Zor'da toplam 20 sınama geç", "stat": "hard_trials", "need": 20, "gold": 500, "open": &"hero8"},
	{"id": "evolve4", "name": "Efsane Cephanelik", "text": "Bir turda 4 evrim yap", "stat": "evolutions", "need": 4, "gold": 200, "open": &"hero10"},
	{"id": "towers7", "name": "Kule Bekçisi", "text": "Bir turda 5 görev ve sınama tamamla", "stat": "quests", "need": 5, "gold": 250, "open": &"hero11"},
	{"id": "rite1", "name": "Söz Dinleyen", "text": "Kralın bir şartını takımca yerine getir", "stat": "rites", "need": 1, "gold": 150, "open": &"hero15"},
	{"id": "far8", "name": "Uzak Diyarlar", "text": "Yeni beş haritadan birinde 8 dakika dayan", "stat": "far_minutes", "need": 8, "gold": 200, "open": &"hero16"},
	{"id": "stolen", "name": "Can Hırsızı", "text": "Bir turda düşmanlardan 300 can çal", "stat": "stolen", "need": 300, "gold": 200, "open": &"hero17"},
	{"id": "rites5", "name": "Kralın Sınavı", "text": "Bir dövüşte 5 şart yerine getir", "stat": "rites", "need": 5, "gold": 250},
	{"id": "far_wins", "name": "Kâşif", "text": "Yeni beş haritanın hepsinde kazan", "stat": "far_wins", "need": 5, "gold": 1500},
	{"id": "seals2", "name": "Mühür Bozan", "text": "Bir dövüşte 2 mühür uyandır", "stat": "seals", "need": 2, "gold": 200},
	{"id": "kills8000", "name": "Biçerdöver", "text": "Bir turda 8000 düşman öldür", "stat": "kills", "need": 8000, "gold": 250},
	{"id": "total50k", "name": "Sürünün Kâbusu", "text": "Toplam 50.000 düşman öldür", "stat": "total_kills", "need": 50000, "gold": 600},
	{"id": "hard", "name": "Çelik İrade", "text": "Zor'da kazan", "stat": "win_hard", "need": 1, "gold": 600},
	{"id": "nightmare", "name": "Kâbustan Uyanan", "text": "Kâbus'ta kazan", "stat": "win_nightmare", "need": 1, "gold": 1500},
	{"id": "heroes5", "name": "Beş Efsane", "text": "Beş ayrı kahramanla kazan", "stat": "winners", "need": 5, "gold": 1000}]

## What an opened thing is called on the reward screen, when it is no weapon or passive.
## Heroes everybody starts with; the others are opened by objectives, as "hero<id>".
const FREE: Array[int] = [Hero.MAGE, Hero.ARCHER, Hero.BLOODLORD, Hero.EXILE, Hero.ROCKETEER]

## Stats that add up over all runs instead of keeping the best one.
const TOTALS: Array[String] = ["hard_elites", "hard_trials"]

const OPENED := {&"slot5": "Beşinci pasif yuvası", &"slot6": "Altıncı pasif yuvası"}

static var path := "user://progress.cfg"
static var gold := 0
static var perks: Array[int] = []
static var opened := 0              ## highest Difficulty that may be chosen
static var level := 0               ## the one chosen
static var maps := 0                ## furthest map that may be chosen
static var map := 0
static var deeds: Array = []
static var best := {}               ## stat -> the most ever reached, for the bars
static var winners: Array = []      ## heroes that have won
static var total_kills := 0
static var best_time := 0.0
static var past: Array[Dictionary] = []     ## the last runs, newest first, see Past
static var stones := {}            ## name of a stone -> how many of it, see Stones
static var builds := {}            ## name of a hero -> {"at": which of the three is in use, "sets": [six names each]}
static var thanked := false        ## the first stones were handed out
static var _booked := {}           ## the last runs, by their seed -> [stones, gold] taken home already: nobody gets them twice
static var _tried := {}            ## builds while everything is open for trying, never saved
static var new_stones: Array = []   ## those nobody has looked at yet
static var found: Array[Dictionary] = []        ## what the last run brought: id, tier, was, gold
static var volume := 0.7
static var music := 0.5
static var rich := true             ## pictures with everything, or light ones for a weak graphics card (Quality)
static var keep := true             ## bots leave no trace
static var all_open := false         ## started with "open": every hero can be tried, nothing is saved differently


## The save lies in the user's own folder, not next to the game, so every new version finds it again. Things are saved by
## name, never by place in a list, so a version may add upgrades or objectives anywhere. If the file is broken the copy
## from the run before is read.
static func load_all() -> void:
	var f := ConfigFile.new()
	if f.load(path) != OK or not f.has_section("run"):
		var spare := ConfigFile.new()
		if spare.load(path + ".bak") == OK:
			f = spare
	gold = maxi(int(f.get_value("run", "gold", 0)), 0)
	perks = ranks_from(f.get_value("run", "ranks", f.get_value("run", "perks", [])))
	opened = clampi(int(f.get_value("run", "opened", 0)), 0, Difficulty.NAMES.size() - 1)
	level = clampi(int(f.get_value("run", "level", 0)), 0, opened)
	maps = clampi(int(f.get_value("run", "maps", 0)), 0, Maps.KEEP)
	map = Maps.clean(int(f.get_value("run", "map", 0)))
	if not Maps.open(map, maps):
		map = 0
	deeds = f.get_value("run", "deeds", [])
	best = f.get_value("run", "best", {})
	winners = f.get_value("run", "winners", [])
	total_kills = int(f.get_value("run", "total_kills", 0))
	best_time = float(f.get_value("run", "best_time", 0.0))
	var bag := ConfigFile.new()
	if (bag.load(stones_path()) != OK or not bag.has_section("bag")) and bag.load(stones_path() + ".bak") != OK:
		bag.clear()
	stones = _dictionary(bag.get_value("bag", "stones", {}))
	builds = _dictionary(bag.get_value("bag", "builds", {}))
	_booked = _dictionary(bag.get_value("bag", "booked", {}))
	_tried = {}
	thanked = bool(bag.get_value("bag", "thanked", false))
	var fresh: Variant = bag.get_value("bag", "new", [])
	new_stones = fresh if fresh is Array else []
	if not thanked:
		_thank()
	volume = clampf(float(f.get_value("sound", "volume", 0.7)), 0.0, 1.0)
	music = clampf(float(f.get_value("sound", "music", 0.5)), 0.0, 1.0)
	# Whoever has not chosen yet: light where the graphics are part of the processor, rich everywhere else.
	rich = bool(f.get_value("picture", "rich", RenderingServer.get_video_adapter_type() != RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU))
	var old := ConfigFile.new()
	if old.load(past_path()) != OK:
		old.load(past_path() + ".bak")
	past = Past.clean(old.get_value("past", "runs", []))


## The runs played lie in a file of their own: the save is written often and has to stay small.
static func past_path() -> String:
	return path.get_basename() + "_runs.cfg"


## The stones as well: up to 0.20.0 every version writes the save anew with only what it knows, and would throw them away.
static func stones_path() -> String:
	return path.get_basename() + "_stones.cfg"


## Keeps a run. One that was left and ended later after all replaces what was written when it was left.
static func remember(run: Dictionary) -> void:
	past = past.filter(func(o: Dictionary) -> bool: return o.get("run") != run["run"] or o.get("end", "") != "left")
	past.push_front(run)
	past = past.slice(0, Past.KEPT)
	if keep:
		var f := ConfigFile.new()
		f.set_value("past", "runs", past)
		_write(f, past_path())


## Ranks by name. Up to 0.10.1 there was only a plain list in the order of that time; it is still written for those versions.
static func ranks_from(saved: Variant) -> Array[int]:
	if saved is Array:
		return Perks.clean(saved)
	var out: Array[int] = []
	for perk in Perks.LIST:
		out.append(int((saved as Dictionary).get(str(perk["id"]), 0)) if saved is Dictionary else 0)
	return Perks.clean(out)


static func save_all() -> void:
	if not keep:
		return
	var f := ConfigFile.new()
	var ranks := {}
	for i in Perks.LIST.size():
		ranks[str(Perks.LIST[i]["id"])] = perks[i]
	for key: String in ["gold", "perks", "opened", "level", "maps", "map", "deeds", "best", "winners", "total_kills", "best_time", "ranks"]:
		f.set_value("run", key, {"gold": gold, "perks": perks, "ranks": ranks, "opened": opened, "level": level, "maps": maps, "map": map, "deeds": deeds,
				"best": best, "winners": winners, "total_kills": total_kills, "best_time": best_time}[key])
	f.set_value("sound", "volume", volume)
	f.set_value("sound", "music", music)
	f.set_value("picture", "rich", rich)
	_write(f, path)
	var bag := ConfigFile.new()
	for pair: Array in [["stones", stones], ["builds", builds], ["booked", _booked], ["thanked", thanked], ["new", new_stones]]:
		bag.set_value("bag", pair[0], pair[1])
	_write(bag, stones_path())


## Written aside first: a crash or a power cut in between must not cost anybody their progress.
static func _write(f: ConfigFile, to: String) -> void:
	if f.save(to + ".new") != OK:
		return
	if FileAccess.file_exists(to):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(to), ProjectSettings.globalize_path(to + ".bak"))
	DirAccess.rename_absolute(ProjectSettings.globalize_path(to + ".new"), ProjectSettings.globalize_path(to))


## Everything objectives have opened so far.
static func unlocked() -> Array:
	var out := []
	for d in DEEDS:
		if d.has("open") and d["id"] in deeds and not str(d["open"]).begins_with("hero"):
			out.append(d["open"])
	return out


static func hero_open(hero: int) -> bool:
	return all_open or hero in FREE or DEEDS[deed_of(hero)]["id"] in deeds


## Place in DEEDS of the objective that opens this hero, or -1 for the first ones.
static func deed_of(hero: int) -> int:
	for i in DEEDS.size():
		if DEEDS[i].get("open", &"") == StringName("hero%d" % hero):
			return i
	return -1


## How an opened thing looks and what it is called, whether weapon, passive, slot or hero.
static func prize(id: StringName) -> Dictionary:
	if id == &"":
		return {"icon": "gold", "tone": Look.GOLD, "name": "", "full": ""}
	if Arsenal.LIST.has(id):
		var called: String = Arsenal.LIST[id]["name"]
		return {"icon": str(id), "tone": Look.tone(id), "name": called, "full": ("Silah: " if Arsenal.kind(id) == Arsenal.Kind.WEAPON else "Pasif: ") + called}
	if str(id).begins_with("hero"):
		var who := HeroInfo.LIST[int(str(id).trim_prefix("hero"))]
		return {"icon": str(id), "tone": who["tone"], "name": who["name"], "full": "Kahraman: " + str(who["name"])}
	return {"icon": "collector", "tone": Look.GOLD, "name": OPENED[id], "full": OPENED[id]}


## What this player brings into a run with this hero: ranks, unlocks and stones, as they travel to the others.
static func loadout(hero: int) -> Array[int]:
	return Perks.pack(perks, unlocked(), tiers(), build(hero))


# --- stones -------------------------------------------------------------------------------------

static func _dictionary(saved: Variant) -> Dictionary:
	return saved if saved is Dictionary else {}


## Three to begin with, and for those who have played before one for every map they have won and one for the black knight.
static func _thank() -> void:
	thanked = true
	var gifts: Array[StringName] = Stones.FIRST.duplicate()
	var earned := 1 if "knight" in deeds else 0
	for m in Maps.LIST.size():
		earned += 1 if int(best.get("win%d" % m, 0)) > 0 else 0
	gifts.append_array(Stones.THANKS.slice(0, earned))
	for id in gifts:
		stones[str(id)] = int(stones.get(str(id), 0)) + 1
		if not str(id) in new_stones:
			new_stones.append(str(id))


static func is_new(id: StringName) -> bool:
	return str(id) in new_stones


## Is there a stone in the bag that nobody has looked at?
static func unseen() -> bool:
	return not new_stones.is_empty()


static func see(id: StringName) -> void:
	if is_new(id):
		new_stones.erase(str(id))
		save_all()


static func copies(id: StringName) -> int:
	return _real(id) if not all_open else Stones.NEED[-1]


static func _real(id: StringName) -> int:
	return maxi(int(stones.get(str(id), 0)), 0)


## Stone -> tier, only those he has.
static func tiers() -> Dictionary:
	var out := {}
	for id in Stones.KEYS:
		if copies(id) > 0:
			out[id] = Stones.tier_of(copies(id))
	return out


const TABS := 3

## A hero's three sets of six, whatever the file says.
static func _sets(hero: int) -> Dictionary:
	var key: String = HeroInfo.KEYS[hero]
	if all_open and _tried.is_empty():
		_tried = builds.duplicate(true)
	var from := _tried if all_open else builds
	if not (from.get(key) is Dictionary and from[key].get("sets") is Array):
		from[key] = {"at": 0, "sets": []}
	var b: Dictionary = from[key]
	while b["sets"].size() < TABS:
		b["sets"].append([])
	for n in TABS:
		if not b["sets"][n] is Array:
			b["sets"][n] = []
		while b["sets"][n].size() < Stones.SLOTS * 2:
			b["sets"][n].append("")
	return b


static func tab(hero: int) -> int:
	return clampi(int(_sets(hero).get("at", 0)), 0, TABS - 1)


static func set_tab(hero: int, n: int) -> void:
	_sets(hero)["at"] = clampi(n, 0, TABS - 1)
	save_all()


## The six stones in use: three for E, three for R, &"" for an empty socket. Nothing he does not own, nothing twice.
static func build(hero: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var saved: Array = _sets(hero)["sets"][tab(hero)]
	for i in Stones.SLOTS * 2:
		var id := StringName(str(saved[i]))
		out.append(id if id in Stones.KEYS and copies(id) > 0 and not id in out else &"")
	return out


## Puts a stone into a socket, or takes out what is there (&""). One that sits somewhere else in this hero moves, and what was
## here goes there.
static func socket(hero: int, place: int, id: StringName) -> void:
	var now := build(hero)
	var before := now.find(id) if id != &"" else -1
	if before >= 0:
		now[before] = now[place]
	now[place] = id
	set_build(hero, now)


static func set_build(hero: int, ids: Array[StringName]) -> void:
	_sets(hero)["sets"][tab(hero)] = ids.map(func(id: StringName) -> String: return str(id))
	save_all()


const BOOKS := 12                     ## as many runs back

## Books the gold and the stones a run brought. Whoever leaves a run and comes back to it, even after others in between, is
## not paid for the same things again.
static func take_home(sim: RunSim, slot: int) -> void:
	var all := sim.players[slot].finds
	var run := sim.spawn_rng.seed
	var before: Variant = _booked.get(run)
	if not (before is Array and before.size() == 2):
		before = [0, 0]
	var from := maxi(int(before[0]), 0)
	gold += maxi(int(sim.players[slot].gold) - int(before[1]), 0)
	_booked.erase(run)                       # the newest stands last
	_booked[run] = [maxi(all.size(), from), maxi(int(sim.players[slot].gold), int(before[1]))]
	while _booked.size() > BOOKS:
		_booked.erase(_booked.keys()[0])
	found.clear()
	for id in all.slice(from):
		var was := Stones.tier_of(_real(id))
		if was == Stones.TIERS:
			gold += Stones.SPARE_GOLD
			found.append({"id": id, "tier": was, "was": was, "gold": Stones.SPARE_GOLD})
			continue
		stones[str(id)] = _real(id) + 1
		if was == 0 and not str(id) in new_stones:
			new_stones.append(str(id))
		found.append({"id": id, "tier": Stones.tier_of(_real(id)), "was": was, "gold": 0})


## How far this run got in every stat an objective may ask for.
static func measure(sim: RunSim, slot: int) -> Dictionary:
	var p := sim.players[slot]
	var won := sim.phase == RunSim.Phase.WON
	var ranks := 0
	for w in p.weapons:
		ranks = maxi(ranks, mini(p.rank(w), 5))
	var out := {"minutes": int(sim.time / 60.0), "level": p.level, "best_rank": ranks, "passives": p.passives.size(), "chests": p.collected,
			"evolutions": p.ranks.keys().filter(func(id: StringName) -> bool: return p.evolved(id)).size(), "kills": p.kills, "tasks": sim.tasks_done, "trials": sim.trials_done,
			"boons": sim.boons_done, "quests": sim.quests_done, "knights": sim.knights_done, "seals": sim.seals_done, "total_kills": total_kills, "winners": winners.size(),
			"hard1": 1 if won and sim.level >= 1 and sim.map == Maps.DESERT else 0, "hard_elites": sim.elites_done if sim.level >= 1 else 0, "hard_trials": sim.trials_done if sim.level >= 1 else 0,
			"win_hard": 1 if won and sim.level >= 1 else 0, "win_nightmare": 1 if won and sim.level >= 2 else 0, "rites": sim.rites_done, "stolen": int(p.stolen),
			"far_minutes": int(sim.time / 60.0) if sim.map > Maps.KEEP else 0}
	for m in Maps.LIST.size():
		out["win%d" % m] = 1 if won and sim.map == m else 0
	return out


## Books a finished run. Returns the objectives reached for the first time.
static func finish(sim: RunSim, slot: int) -> Array[Dictionary]:
	var p := sim.players[slot]
	var won := sim.phase == RunSim.Phase.WON
	if won and not p.hero in winners:
		winners.append(p.hero)
	total_kills += p.kills
	var now := measure(sim, slot)
	var fresh: Array[Dictionary] = []
	for stat: String in now:
		best[stat] = int(best.get(stat, 0)) + int(now[stat]) if stat in TOTALS else maxi(int(best.get(stat, 0)), int(now[stat]))
	best["far_wins"] = range(Maps.KEEP + 1, Maps.LIST.size()).filter(func(m: int) -> bool: return int(best.get("win%d" % m, 0)) > 0).size()
	for d in DEEDS:
		if int(best.get(d["stat"], 0)) >= int(d["need"]) and not d["id"] in deeds:
			deeds.append(d["id"])
			gold += int(d["gold"])
			fresh.append(d)
	take_home(sim, slot)
	best_time = maxf(best_time, sim.time)
	if won:
		opened = maxi(opened, mini(sim.level + 1, Difficulty.NAMES.size() - 1))
		if sim.map < Maps.KEEP:
			maps = maxi(maps, sim.map + 1)
	save_all()
	return fresh


static func share(d: Dictionary) -> float:
	return 1.0 if d["id"] in deeds else clampf(float(best.get(d["stat"], 0)) / float(d["need"]), 0.0, 1.0)


static func buy(index: int) -> bool:
	var rank := perks[index]
	var price := Perks.price(index, rank)
	if rank >= int(Perks.LIST[index]["top"]) or gold < price:
		return false
	gold -= price
	perks[index] += 1
	save_all()
	return true


## Everything back, for another try.
static func refund() -> void:
	for i in Perks.LIST.size():
		for r in perks[i]:
			gold += Perks.price(i, r)
		perks[i] = 0
	save_all()
