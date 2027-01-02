class_name PlayerState
extends RefCounted
## One player's character. Plain data, no nodes; what the numbers do is up to the Hero classes and Gear.

const RADIUS := 0.4
const LEVEL_HEAL := 8.0
const SPEED := 5.6              ## metres per second, all classes
const ULT_LEVEL := 6            ## the ultimate unlocks here

var hero := Hero.MAGE
var pos := Vector2.ZERO
var prev_pos := Vector2.ZERO
var facing := 0.0               ## yaw, radians
var moving := false
var alive := true               ## false = down; in a party friends can help
var gone := false               ## not connected: takes no part until back
var auto_aim := true            ## what the player last asked for, so everyone can draw it
var felled_by := &""            ## what brought him down the last time, see Perils
var downs := 0
var returns_in := 0.0           ## seconds until getting up without help
var revive := 0.0               ## 0..1, help so far
var safe_left := 0.0            ## nothing hurts right after getting up
var safe_from := &""            ## what gave it, nothing if it was the rule about getting up
var safe_by := 0                ## and whose it is, a slot
var hp := 100.0
var max_hp := 100.0
var regen := 0.4
var tonic := 0.0                ## how much of it came from potions
var born_regen := 0.4           ## and how much the class has from the start
var armor := 0.0
var born_armor := 0.0
var speed := SPEED
var pickup := 2.6

# Multipliers that passives, ancient powers and the blacksmith add to.
var might := 1.0                ## all damage
var haste := 1.0                ## weapons and abilities recover this much faster
var area := 1.0                 ## radius of everything round
var lasting := 1.0              ## duration of effects
var physical := 1.0             ## on top of might, for weapons and abilities of steel (Arsenal.type)
var sorcery := 1.0              ## and for the others
var ready := 1.0                ## E and R recover this much faster, on top of haste
var tamer := 1.0                ## what fights for him hits this much harder
var mercy := 1.0                ## what he gives back to himself and his friends with his abilities
var extra := 0                  ## more missiles, axes, kegs...
var crit := 0.0                 ## chance
var crit_power := 2.0
var leech := 0.0                ## share of the damage dealt that comes back as health
var born_leech := 0.0           ## what the class has of it from the start
var leech_top := 0.0            ## at most this much a second
var leech_left := 0.0           ## how much of that is still free right now
var brim := 0.0                 ## share of full health that stolen health may pile up as a shield
var stolen := 0.0               ## health taken from enemies in this run
var wisdom := 1.0               ## experience
var greed := 1.0                ## gold
var boon_time := 1.0            ## length of the commander's boons
var spirit := 0                 ## endless upgrade from the blacksmith
var rerolls := 1                ## times the cards may be drawn again
var passive_slots := Arsenal.PASSIVE_SLOTS
var locked: Array[StringName] = []      ## not opened yet, never offered

# Stones, see Stones and Sockets. Where there are two numbers the first is for E and the second for R.
var sockets: Array[StringName] = [&"", &"", &"", &"", &"", &""]     ## three in E, three in R
var tiers: Array[int] = [0, 0, 0, 0, 0, 0]
var owned := PackedByteArray()          ## his tier of every stone when the run began, decides what he finds
var finds: Array[StringName] = []       ## what he found in this run
var quick: Array[float] = [0.0, 0.0]    ## sapphire: recovers this much faster
var ambered: Array[float] = [0.0, 0.0]  ## seconds amber took off since the last use
var bled: Array[float] = [0.0, 0.0]     ## health the bloodstone gave since the last use
var grown: Array[float] = [0.0, 0.0]    ## full health coral has added
var keen_share: Array[float] = [0.0, 0.0]       ## more physical and more ability damage for a while
var keen_left: Array[float] = [0.0, 0.0]
var jade_armor := 0.0
var jade_feet := 0.0
var jade_left := 0.0
var gave: Dictionary[StringName, float] = {}    ## what stones gave that is neither damage nor health, see Sockets.gave
var used: Array[float] = [-1.0, -1.0]   ## when each was used last
var casting := 0                ## the ability that is being used at this moment
var star := 0.0                 ## starstone: an R that is going on reaches this much further
var star_left := 0.0
var rush := 0.0                 ## lapis: E recovers this much faster for a while
var rush_left := 0.0

# What Powers added last tick, so it can take it back.
var t_might := 0.0
var t_haste := 0.0
var t_area := 0.0
var t_speed := 0.0
var t_armor := 0.0
var t_jade := 0.0               ## the part of it that comes from the stone
var t_regen := 0.0
var t_extra := 0

# The ancient powers' own counters.
var plates := 0
var plates_left := 0.0
var collected := 0              ## chests opened
var feast_left := 0.0
var bloom := 0
var bloom_left := 0.0
var walked := 0.0
var camps := 0
var study := 0
var study_left := 0.0
var still := 0.0                ## seconds without moving
var mark_level := 0
var mark_speed := SPEED
var fleet := 0.0                ## speed from the plague trail
var bounty := 0

var boon := &""                 ## from the commander's tower
var boon_left := 0.0
var shield := 0.0               ## soaks up damage first, change it with shield_to()
var shield_until := 0.0
var pearl_until := 0.0          ## the part of it that a pearl gave (Sockets) has its own end
var pearl_rest := 0.0           ## a smaller pearl that lasts longer: so much is left when the bigger one ends, until then and from him
var pearl_rest_until := 0.0
var pearl_rest_by := -1
var shield_icy := false         ## bursts into frost when it ends
var shield_parts: Dictionary[StringName, float] = {}    ## which source gave how much of it
var shield_givers: Dictionary[StringName, Dictionary] = {}      ## the slots of those it came from and how much each gave
var shot_until := 0.0          ## until then the shots of a king only graze him
var ice_ready := false          ## the ice armour will take the next blow
var breath_until := 0.0
var trail_at := Vector2.INF
var carrying := &""             ## powder for the trebuchet
var sacks := 0                  ## supplies on the back

var level := 1
var xp := 0
var gold := 0.0                 ## found in this run
var pending_levels := 0
var pending_chests := 0
var pending_runes := 0
var picks := 0                  ## cards chosen so far
var offers: Array[StringName] = []
var offer_kind := &""           ## level, chest or rune
var ranks: Dictionary[StringName, int] = {}
var weapons: Array[StringName] = []     ## in the order learnt, the class weapon first
var passives: Array[StringName] = []
var gear_wait: Dictionary[StringName, float] = {}
var kills := 0
# What kept him and his friends alive, by source, for the table after the run. No rule looks at it.
var healed: Dictionary[StringName, float] = {}      ## health really given back
var warded: Dictionary[StringName, float] = {}      ## damage that never reached anybody's health
var mended := 0.0               ## everything that came back to him, whoever gave it; the screen shows it as green numbers
var healed_friends := 0.0       ## the part of it that went to others
var warded_friends := 0.0
var thorns_wait := 0.0
var reborn := false             ## the phoenix feather is spent

# Weapon, E and R: numbers come from Arsenal.
var bolt_damage := 15.0
var bolt_interval := 0.58
var bolt_count := 1
var bolt_pierce := 0
var bolt_splash := 0.0
var bolt_bounce := 0
var bolt_wait := 0.0
var bolt_speed := 21.0
var bolt_life := 0.85
var aim_range := 16.0           ## auto aim looks this far
var skill_cooldown := 6.0
var skill_wait := 0.0
var charge_top := 1             ## how many uses of E may be saved up
var charges := 1
var casts := 0                  ## how often E was used, for the view
var ult_cooldown := 45.0
var ult_wait := 0.0

# Mage.
var flow := 0.0                 ## seconds left of the passive
var meteor_damage := 120.0
var meteor_radius := 3.8
var ice_damage := 130.0
var ice_radius := 11.0
var ice_seconds := 3.0

# A leap, charge or step under way: nothing can hurt the player meanwhile.
var dash_left := 0.0            ## seconds
var dash_dir := Vector2.ZERO
var dash_speed := 0.0

# Archer.
var stride := 0.0               ## metres run towards the next giant arrow
var stride_needed := 12.0
var leap_arrows := 5
var leap_power := 1.0
var rain_damage := 20.0         ## per drop, four drops a second
var rain_radius := 6.5
var rain_seconds := 4.0

# Warrior.
var blade_reach := 3.3
var blade_arc := 150.0          ## degrees
var lifesteal := 0.0            ## health per enemy hit
var rage := 0.0                 ## enemies hit towards the next rage
var rage_needed := 90.0
var rage_left := 0.0            ## seconds
var rage_seconds := 5.0
var charge_damage := 50.0
var charge_width := 1.7
var charge_shield := 14.0       ## percent of full health
var charge_hit := PackedInt32Array()    ## uids already struck by this charge
var roar_radius := 10.0
var roar_damage := 60.0
var guard_seconds := 5.0
var guard_left := 0.0

# Priest.
var faith := 0.0                ## hits towards the next burst of light
var faith_needed := 45.0
var ward_damage := 15.0
var ward_radius := 4.2
var ward_seconds := 5.0
var ward_heal := 4.0
var miracle_damage := 100.0
var miracle_radius := 11.0
var miracle_heal := 0.4
var miracle_shield := 2.5

# Rogue.
var combo := 0.0                ## recent kills
var combo_left := 0.0           ## seconds until it fades
var step_damage := 50.0
var step_radius := 2.8
var dance_damage := 45.0
var dance_seconds := 2.4
var dance_targets := 2
var dance_left := 0.0

# --- barbarian
var strikes := 0                ## swings so far; also the monk's and the bard's
var auto := false               ## he aims by himself
var mark := 0                   ## uid + 1 of whom his next blow is meant for, 0 = nobody: see RunSim._take_aim
var gather_left := 0.0          ## seconds he still crouches before he leaps
var slam_damage := 130.0
var slam_radius := 3.4
var wrath_damage := 26.0        ## on top of the axes
var wrath_seconds := 4.0
var wrath_left := 0.0           ## cannot die while this runs

# --- necromancer
var dead := 0                   ## kills towards the next skeleton
var dead_needed := 16
var spear_damage := 90.0
var spear_count := 1
var army_damage := 36.0
var army_count := 6
var army_seconds := 12.0

# --- shaman
var chain_jumps := 2
var spirits := 0                ## struck by lightning, towards the ancestors' wrath
var spirits_needed := 45
var totem_damage := 34.0
var totem_count := 1            ## how many may stand at once
var totem_seconds := 10.0
var storm_damage := 34.0
var storm_seconds := 5.0
var storm_left := 0.0

# --- druid
var thorn_reach := 3            ## thorns in a line
var blossoms := 0               ## kills towards the next flower
var blossoms_needed := 22
var vine_damage := 16.0
var vine_radius := 4.4
var vine_seconds := 3.0
var bear_damage := 55.0
var bear_seconds := 8.0
var bear_left := 0.0

# --- paladin
var smash_reach := 2.0          ## how far ahead the mace comes down
var smash_radius := 1.9
var oath := 0.0                 ## hits towards the next shield
var oath_needed := 60.0
var discus_damage := 45.0
var discus_bounces := 4
var discus_count := 1
var fort_damage := 22.0
var fort_radius := 5.5
var fort_seconds := 6.0

# --- monk
var kick_damage := 45.0
var kick_width := 1.5
var focus_left := 0.0
var wyrm_damage := 26.0
var wyrm_seconds := 7.0
var wyrm_left := 0.0

# --- bard
var echo_damage := 40.0
var echo_radius := 7.5
var finale_damage := 34.0
var finale_radius := 8.0
var finale_seconds := 5.0
var finale_left := 0.0
var tune_left := 0.0            ## quickened by a bard, see Powers

# --- lord of blood
var cup := 0.0                  ## drained towards the next feast
var cup_needed := 26.0
var pool_damage := 14.0
var pool_radius := 2.6
var pool_seconds := 1.4
var pool_left := 0.0
var plague_damage := 130.0
var plague_radius := 5.5

# --- exile
var wing := 0                   ## which of the three strides came last
var wing_left := 0.0            ## seconds until the next one counts as the first again
var wing_due := false           ## the cut at the end of it is still to come
var wing_damage := 34.0
var wing_radius := 2.3
var runes := 0                  ## loaded blows
var whole_damage := 120.0
var whole_seconds := 9.0
var whole_left := 0.0

# --- rocketeer
var thrill := 0.0               ## recent kills
var thrill_left := 0.0
var trap_damage := 60.0
var trap_count := 3
var king_damage := 260.0
var king_radius := 5.5

# --- warden of the lantern
var soul := 0                   ## in the lantern
var hook_damage := 48.0
var hook_reach := 9.0
var wall_damage := 70.0
var wall_radius := 5.5
var wall_seconds := 6.0

# --- master of time
var sand := 0.0                 ## hits towards the next turn of the hourglass
var trace: Array[Vector3] = []  ## x, health, z: where he was during the last seconds, see TimeHero.remember
var warp_damage := 9.0
var warp_radius := 4.2
var warp_seconds := 4.0
var warp_left := 0.0            ## stands in a place where time runs quickly, see Powers
var rewind_damage := 130.0
var rewind_radius := 5.0
var rewind_heal := 0.0          ## of full health, on top of what comes back

# --- seer of the deep
var tide_hits := 0.0            ## towards the next standing arm
var tide_damage := 55.0
var kraken_damage := 30.0
var kraken_radius := 5.0
var kraken_arms := 4
var kraken_seconds := 7.0


func rank(id: StringName) -> int:
	return ranks.get(id, 0)


func evolved(id: StringName) -> bool:
	return ranks.get(id, 0) >= Arsenal.EVOLVED


## Gives health back and remembers what did it. `giver` is the friend it comes from, if it comes from one.
func heal(amount: float, from: StringName, giver: PlayerState = null) -> void:
	var before := hp
	if giver != null:
		amount *= giver.mercy
	hp = minf(hp + amount, max_hp)
	if hp > before and alive:
		mended += hp - before
		var to := self if giver == null else giver
		note(to.healed, from, hp - before)
		if to != self:
			to.healed_friends += hp - before


## Health taken from an enemy. With `brim` (or the share of full health given here) what is too much becomes a shield.
func steal(amount: float, from: StringName, now: float, most := 0.0) -> void:
	if not alive or amount <= 0.0:
		return
	var free := max_hp - hp
	stolen += minf(amount, free)
	heal(amount, from)
	over_brim(amount - free, from, now, most)


func over_brim(amount: float, from: StringName, now: float, most := 0.0) -> void:
	var top := maxf(brim, most) * max_hp
	if amount > 0.0 and top > bare():
		shield_to(minf(bare() + amount, top), from)
		shield_until = maxf(shield_until, now + 6.0)


## Health that several things give at once: [[source, weight], ...].
func heal_mixed(amount: float, parts: Array[Array]) -> void:
	var before := hp
	hp = minf(hp + amount, max_hp)
	if hp > before and alive:
		mended += hp - before
		_split(healed, hp - before, parts)


## Damage he was spared, and by what.
func ward(amount: float, from: StringName, giver: PlayerState = null) -> void:
	if amount <= 0.0:
		return
	var to := self if giver == null else giver
	note(to.warded, from, amount)
	if to != self:
		to.warded_friends += amount


func ward_mixed(amount: float, parts: Array[Array]) -> void:
	if amount > 0.0:
		_split(warded, amount, parts)


static func note(book: Dictionary[StringName, float], from: StringName, amount: float) -> void:
	book[from] = book.get(from, 0.0) + amount


static func _split(book: Dictionary[StringName, float], amount: float, parts: Array[Array]) -> void:
	var sum := 0.0
	for part in parts:
		sum += maxf(part[1], 0.0)
	for part in parts:
		if part[1] > 0.0001:
			note(book, part[0], amount * part[1] / sum)


## The shield is this strong from now on; whatever is new about it comes from `from`.
## A pearl (Sockets) lies on top of all the others: they are reckoned without it, see bare(). Only the pearl itself gives the whole.
func shield_to(amount: float, from: StringName, giver := -1) -> void:
	var pearl: float = shield_parts.get(&"pearl", 0.0) if from != &"pearl" else 0.0
	amount += pearl
	if absf(amount - shield) < 0.001:          # as strong as it was: taking the pearl off and putting it back rounds
		return
	if giver >= 0 and amount > shield:
		if shield_parts.get(from, 0.0) <= 0.0 or not shield_givers.has(from):
			shield_givers[from] = {}
		shield_givers[from][giver] = shield_givers[from].get(giver, 0.0) + amount - shield
	if amount < shield:
		shield_parts.clear()
		shield_parts[from] = amount - pearl
		if pearl > 0.0:
			shield_parts[&"pearl"] = pearl
		shield_givers[from] = {giver: amount - pearl} if giver >= 0 else {}
	elif amount > shield:
		note(shield_parts, from, amount - shield)
	shield = amount


## A pearl comes on top of every other shield, but the same one is made whole again and not piled up with every use. Of two
## different ones the bigger counts, and the smaller takes over if it lasts longer.
func pearl_to(whole: float, until: float, giver: int) -> void:
	var now: float = shield_parts.get(&"pearl", 0.0)
	if now <= 0.0:
		pearl_rest = 0.0
	if whole > now + 0.001:
		if now > 0.0 and pearl_until > until:
			var by: Dictionary = shield_givers.get(&"pearl", {})
			pearl_rest = now
			pearl_rest_until = pearl_until
			pearl_rest_by = giver
			for one: int in by:
				if by[one] > by.get(pearl_rest_by, 0.0):
					pearl_rest_by = one
		shield_to(shield + whole - now, &"pearl", giver)
		pearl_until = until
	elif whole > now - 0.001:
		pearl_until = maxf(pearl_until, until)
	elif until > pearl_until:
		pearl_rest = whole
		pearl_rest_until = until
		pearl_rest_by = giver


## Its time is up: true when nothing of it is left.
func pearl_ends(now: float) -> bool:
	var part: float = shield_parts[&"pearl"]
	var left := minf(part, pearl_rest) if now < pearl_rest_until else 0.0
	pearl_rest = 0.0
	shield = maxf(shield - part + left, 0.0)
	if left <= 0.0:
		shield_parts.erase(&"pearl")
		return true
	shield_parts[&"pearl"] = left
	shield_givers[&"pearl"] = {pearl_rest_by: left}
	pearl_until = pearl_rest_until
	return false


func bare() -> float:
	return shield - shield_parts.get(&"pearl", 0.0)


## Takes this much off the shield, the oldest part first, but before all of them the pearl's: that one fades soonest.
## `players` to thank the friends it came from.
func shield_off(amount: float, players: Array[PlayerState]) -> void:
	shield -= amount
	var parts := shield_parts.keys()
	if shield_parts.has(&"pearl"):
		parts.erase(&"pearl")
		parts.push_front(&"pearl")
	for from: StringName in parts:
		var part := minf(shield_parts[from], amount)
		var by: Dictionary = shield_givers.get(from, {})
		var share := part / maxf(shield_parts[from], 0.0001)
		var own := part
		for giver: int in by:
			var his: float = by[giver] * share
			by[giver] -= his
			own -= his
			ward(his, from, players[giver] if giver < players.size() else null)
		if own > 0.001:
			ward(own, from)
		amount -= part
		shield_parts[from] -= part
		if shield_parts[from] <= 0.0:
			shield_parts.erase(from)
		if amount <= 0.0:
			return


## Nothing hurts him for this long. Whoever protects him the longest gets the credit.
func shelter(seconds: float, from: StringName, by: int) -> void:
	if seconds > safe_left:
		safe_left = seconds
		safe_from = from
		safe_by = by


## How much quicker than written E (Stones.E) or R (Stones.R) recovers.
func recovery(part: int) -> float:
	return haste * ready * (1.35 if ranks.has(&"echo") else 1.0) * (1.0 + quick[part - 1] + (rush if part == Stones.E and rush_left > 0.0 else 0.0))


func thank(stone: StringName, amount: float) -> void:
	if amount > 0.0:
		gave[stone] = gave.get(stone, 0.0) + amount


## How many stones he carries.
func stones() -> int:
	return sockets.size() - sockets.count(&"")


func xp_needed() -> int:
	var l := level - 1
	return 5 + 4 * l + int(0.6 * l * l)
