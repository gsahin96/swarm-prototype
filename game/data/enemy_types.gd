class_name EnemyTypes
extends RefCounted
## Balance numbers for the horde. Index = type id, the same id co-op would send.

const GRUNT := 0
const RUNNER := 1
const BRUTE := 2
const ELITE := 3
const BOSS := 4
const COUNT := 5

const SPEED: Array[float] = [3.0, 4.7, 2.3, 2.7, 2.6]
const SCALE: Array[float] = [1.0, 0.8, 1.6, 2.4, 4.0]
const HP: Array[float] = [22.0, 14.0, 110.0, 700.0, Boss.HEALTH]
const DAMAGE: Array[float] = [7.0, 5.0, 15.0, 22.0, 11.0]
const XP: Array[int] = [1, 1, 4, 30, 0]
## Seconds between raising the weapon and the hit: your chance to step away.
const WINDUP: Array[float] = [0.26, 0.18, 0.34, 0.4, 0.45]
## How far a hit shoves this type.
const PUSH: Array[float] = [1.0, 1.2, 0.35, 0.05, 0.0]
