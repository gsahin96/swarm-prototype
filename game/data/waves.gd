class_name Waves
extends RefCounted
## What the run throws at the players over time.

const RUN_SECONDS := 600.0
const FIRST_ELITE := 90.0
const ELITE_EVERY := 60.0
const MAX_ALIVE := 700              ## more than that and nobody finds himself on the screen any more
## They come in waves. One begins with every minute and lasts FIGHT seconds; then whoever is left runs away and the
## players can breathe, pick things up and drink. Elites, formations and the cursed towers come during the fight.
const WAVE := 60.0
const FIGHT := 42.0
const COUNT := 10
const WORTH := 1.3                  ## what a crystal counts for, as fewer are killed than if they never stopped coming
const BOSS_ARRIVES_AFTER := 3.0      ## seconds of quiet between the horde and the boss
const WARLORD_AT := 330.0           ## the black knight takes the elite's place at this moment
## Moments when many come at once: a closing ring, or a stampede from one side.
const FORMATIONS: Array[Array] = [[150.0, &"ring"], [200.0, &"stampede"], [250.0, &"ring"], [335.0, &"stampede"],
		[380.0, &"ring"], [430.0, &"stampede"], [500.0, &"ring"], [545.0, &"stampede"]]
const RING_RADIUS := 17.0
## Towers: when, and whose (Quest.Family: 0 the commander, 1 the sage, 2 the cursed one).
const TOWERS: Array[Array] = [[45.0, 0], [90.0, 1], [155.0, 2], [205.0, 0], [250.0, 1], [310.0, 2], [375.0, 1], [430.0, 0], [481.0, 2], [530.0, 1]]
## seconds -> living enemies the spawner aims for (one player)
const TARGET: Array[Vector2] = [Vector2(0, 8), Vector2(25, 20), Vector2(60, 52),
		Vector2(180, 155), Vector2(300, 268), Vector2(420, 405), Vector2(600, 600)]


## Between two waves.
static func resting(time: float) -> bool:
	return fmod(time, WAVE) >= FIGHT


## The wave that runs or has just ended, from 1.
static func number(time: float) -> int:
	return clampi(int(time / WAVE) + 1, 1, COUNT)


static func target_alive(time: float, player_count: int) -> int:
	var want := TARGET[-1].y
	for i in range(1, TARGET.size()):
		if time < TARGET[i].x:
			want = remap(time, TARGET[i - 1].x, TARGET[i].x, TARGET[i - 1].y, TARGET[i].y)
			break
	return mini(int(want * Party.pick(Party.ENEMIES, player_count)), MAX_ALIVE)


## Limits refills, so a strong build really thins the crowd instead of farming it.
static func spawns_per_second(time: float, player_count: int) -> float:
	return lerpf(14.0, 80.0, clampf(time / RUN_SECONDS, 0.0, 1.0)) * Party.pick(Party.ENEMIES, player_count)


## Grows with what weapons, evolutions and passives add up to by then.
static func hp_scale(time: float) -> float:
	var t := time / 60.0
	return 1.0 + t * 0.3 + t * t * 0.04 + t * t * t * 0.0235


static func damage_scale(time: float) -> float:
	return 1.0 + (time / 430.0) * (time / 430.0)


## Enemies also get faster; late runners keep up with an unupgraded mage.
static func haste(time: float) -> float:
	var t := clampf(time / RUN_SECONDS, 0.0, 1.0)
	return 1.0 + 0.25 * t * t


static func pick_type(time: float, roll: float) -> int:
	var runner := clampf((time - 30.0) / 240.0, 0.0, 0.35)
	var brute := clampf((time - 75.0) / 1000.0, 0.0, 0.2)
	if roll < runner:
		return EnemyTypes.RUNNER
	if roll < runner + brute:
		return EnemyTypes.BRUTE
	var bomber := clampf((time - 120.0) / 4000.0, 0.0, 0.05)
	if roll < runner + brute + bomber:
		return EnemyTypes.BOMBER
	if roll < runner + brute + bomber + clampf((time - 165.0) / 7500.0, 0.0, 0.03):
		return EnemyTypes.CASTER
	return EnemyTypes.GRUNT
