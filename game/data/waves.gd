class_name Waves
extends RefCounted
## What the run throws at the players over time.

const RUN_SECONDS := 600.0
const FIRST_ELITE := 90.0
const ELITE_EVERY := 60.0
const MAX_ALIVE := 950              ## what an ordinary computer still runs smoothly
const BOSS_ARRIVES_AFTER := 3.0      ## seconds of quiet between the horde and the boss
## seconds -> living enemies the spawner aims for (one player)
const TARGET: Array[Vector2] = [Vector2(0, 8), Vector2(25, 20), Vector2(60, 52),
		Vector2(180, 135), Vector2(300, 230), Vector2(420, 380), Vector2(600, 660)]


static func target_alive(time: float, player_count: int) -> int:
	var want := TARGET[-1].y
	for i in range(1, TARGET.size()):
		if time < TARGET[i].x:
			want = remap(time, TARGET[i - 1].x, TARGET[i].x, TARGET[i - 1].y, TARGET[i].y)
			break
	return mini(int(want * Party.pick(Party.ENEMIES, player_count)), MAX_ALIVE)


## Limits refills, so a strong build really thins the crowd instead of farming it.
static func spawns_per_second(time: float, player_count: int) -> float:
	return lerpf(12.0, 75.0, clampf(time / RUN_SECONDS, 0.0, 1.0)) * Party.pick(Party.ENEMIES, player_count)


static func hp_scale(time: float) -> float:
	return 1.0 + time / 210.0 + (time / 360.0) * (time / 360.0)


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
	return EnemyTypes.GRUNT
