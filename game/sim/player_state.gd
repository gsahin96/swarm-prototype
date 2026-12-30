class_name PlayerState
extends RefCounted
## One player's character. Plain data, no nodes; what the numbers do is up to the Hero classes.

const RADIUS := 0.4
const LEVEL_HEAL := 8.0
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
var speed := 5.6
var pickup := 2.6

var level := 1
var xp := 0
var pending_levels := 0
var picks := 0                  ## cards chosen so far
var offers: Array[StringName] = []
var ranks: Dictionary[StringName, int] = {}
var kills := 0

# Weapon, E and R timing: every class.
var bolt_damage := 15.0
var bolt_interval := 0.58
var bolt_count := 1
var bolt_pierce := 0
var bolt_splash := 0.0
var bolt_wait := 0.0
var bolt_speed := 21.0
var bolt_life := 0.85
var aim_range := 16.0           ## auto aim looks this far
var crit := 0.0                 ## chance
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

# A leap or charge under way: nothing can hurt the player meanwhile.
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


func rank(id: StringName) -> int:
	return ranks.get(id, 0)


func heal(amount: float) -> void:
	hp = minf(hp + amount, max_hp)


func xp_needed() -> int:
	var l := level - 1
	return 5 + 4 * l + int(0.35 * l * l)
