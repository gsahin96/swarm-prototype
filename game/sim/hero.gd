class_name Hero
extends RefCounted
## What makes one class play differently. Objects of this kind hold no state:
## everything that changes lives in PlayerState, so a run can be copied or sent as plain data.

const MAGE := 0
const ARCHER := 1
const WARRIOR := 2
const PRIEST := 3
const ROGUE := 4
const BARBARIAN := 5
const NECROMANCER := 6
const SHAMAN := 7
const DRUID := 8
const PALADIN := 9
const MONK := 10
const BARD := 11
const BLOODLORD := 12
const EXILE := 13
const ROCKETEER := 14
const WARDEN := 15
const CHRONIST := 16
const SEER := 17
const COUNT := 18

static var _all: Array[Hero] = []


static func of(id: int) -> Hero:
	if _all.is_empty():
		_all = [MageHero.new(), ArcherHero.new(), WarriorHero.new(), PriestHero.new(), RogueHero.new(),
				BarbarianHero.new(), NecromancerHero.new(), ShamanHero.new(), DruidHero.new(), PaladinHero.new(), MonkHero.new(), BardHero.new(),
				BloodHero.new(), ExileHero.new(), RocketHero.new(), LanternHero.new(), TimeHero.new(), SeaHero.new()]
	return _all[id]


## Starting numbers that no card changes. The rest comes from Arsenal.
func setup(_p: PlayerState) -> void:
	pass


## Runs every tick after moving. `ran` is the distance covered this tick.
func tick(_sim: RunSim, _slot: int, _ran: float) -> void:
	pass


## How fast the weapon recovers because of the passive, 1 = normal.
func fire_rate(_p: PlayerState) -> float:
	return 1.0


## The same with everything else that speeds it up.
func pace(p: PlayerState) -> float:
	return fire_rate(p) * p.haste


## How long before the blow lands a heavy weapon is on its way, in the time of `bolt_wait`. Auto aim chooses whom it is meant for as
## it begins and keeps to him (RunSim._take_aim). 0: the weapon strikes at once, in whatever direction.
func windup(_p: PlayerState) -> float:
	return 0.0


## And how long it drags him along afterwards.
func drag(_p: PlayerState) -> float:
	return 0.25


## Metres per second right now.
func run_speed(p: PlayerState) -> float:
	return p.speed


## One attack in the direction the player faces.
func shoot(_sim: RunSim, _slot: int) -> void:
	pass


## E
func skill(_sim: RunSim, _slot: int, _c: PlayerCommand) -> void:
	pass


## R
func ultimate(_sim: RunSim, _slot: int, _c: PlayerCommand) -> void:
	pass


func on_kill(_p: PlayerState) -> void:
	pass


func on_hurt(_p: PlayerState) -> void:
	pass


## 0..1 for the passive's icon, and whether it is active right now.
func passive_share(_p: PlayerState) -> float:
	return 0.0


func passive_on(_p: PlayerState) -> bool:
	return false


## Where the player points, no further than anything on screen.
static func target(p: PlayerState, c: PlayerCommand) -> Vector2:
	return p.pos + (c.aim - p.pos).limit_length(RunSim.CAST_RANGE)


static func fan(sim: RunSim, slot: int, amount: int, spread_degrees: float, facing: float, scale := 1.0, power_at := -1) -> void:
	var p := sim.players[slot]
	for n in amount:
		var angle := facing + (n - (amount - 1) * 0.5) * deg_to_rad(spread_degrees)
		sim.bolts.fire(p.pos + Exact.facing(angle) * 0.6, angle, p, slot, scale * sim.blow(slot), n == power_at, sim.horde.loud)
	sim.horde.loud = false
