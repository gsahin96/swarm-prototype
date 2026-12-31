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
var downs := 0
var returns_in := 0.0           ## seconds until getting up without help
var revive := 0.0               ## 0..1, help so far
var safe_left := 0.0            ## nothing hurts right after getting up
var hp := 100.0
var max_hp := 100.0
var regen := 0.4
var armor := 0.0
var speed := SPEED
var pickup := 2.6

# Multipliers that passives, ancient powers and the blacksmith add to.
var might := 1.0                ## all damage
var haste := 1.0                ## weapons and abilities recover this much faster
var area := 1.0                 ## radius of everything round
var lasting := 1.0              ## duration of effects
var extra := 0                  ## more missiles, axes, kegs...
var crit := 0.0                 ## chance
var crit_power := 2.0
var wisdom := 1.0               ## experience
var greed := 1.0                ## gold
var boon_time := 1.0            ## length of the commander's boons
var spirit := 0                 ## endless upgrade from the blacksmith
var rerolls := 1                ## times the cards may be drawn again
var passive_slots := Arsenal.PASSIVE_SLOTS
var locked: Array[StringName] = []      ## not opened yet, never offered

# What Powers added last tick, so it can take it back.
var t_might := 0.0
var t_haste := 0.0
var t_area := 0.0
var t_speed := 0.0
var t_armor := 0.0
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
var shield := 0.0               ## soaks up damage first
var shield_until := 0.0
var shield_icy := false         ## bursts into frost when it ends
var ice_ready := false          ## the ice armour will take the next blow
var breath_until := 0.0
var trail_at := Vector2.INF
var carrying := &""             ## powder for the trebuchet
var sacks := 0                  ## supplies on the back

var level := 1
var xp := 0
var xp_bank := 0.0              ## fractions of XP not yet counted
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
var strikes := 0                ## swings so far
var slam_damage := 65.0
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


func rank(id: StringName) -> int:
	return ranks.get(id, 0)


func evolved(id: StringName) -> bool:
	return ranks.get(id, 0) >= Arsenal.EVOLVED


func heal(amount: float) -> void:
	hp = minf(hp + amount, max_hp)


func xp_needed() -> int:
	var l := level - 1
	return 5 + 4 * l + int(0.6 * l * l)
