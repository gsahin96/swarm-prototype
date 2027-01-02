class_name EnemyTypes
extends RefCounted
## Balance numbers for the horde. Index = type id. The boss must stay last, the giants right before him.

const GRUNT := 0
const RUNNER := 1
const BRUTE := 2
const BOMBER := 3                   ## runs at you and leaves a burning keg behind
const CASTER := 4                   ## keeps its distance and throws dark bolts
const ELITE := 5
const WARLORD := 6                  ## the black knight halfway through a run
const BOSS := 7
const COUNT := 8

const SPEED: Array[float] = [3.0, 4.7, 2.3, 4.2, 2.5, 2.7, 2.9, 2.6]
const SCALE: Array[float] = [1.0, 0.8, 1.6, 0.95, 1.1, 2.4, 2.9, 4.0]
const HP: Array[float] = [22.0, 14.0, 110.0, 30.0, 34.0, 700.0, 4200.0, Boss.HEALTH]
const DAMAGE: Array[float] = [7.0, 5.0, 15.0, 0.0, 0.0, 22.0, 17.0, 11.0]
const XP: Array[int] = [1, 1, 4, 2, 2, 30, 80, 0]
## Seconds between raising the weapon and the hit: your chance to step away.
const WINDUP: Array[float] = [0.26, 0.18, 0.34, 0.3, 0.45, 0.4, 0.42, 0.45]
## How far a hit shoves this type.
const PUSH: Array[float] = [1.0, 1.2, 0.35, 1.0, 0.8, 0.05, 0.02, 0.0]
## How far a great blow throws this type off his feet (Horde.hurl), times what the blow says. 0 = never: the kings, and the
## black knight, who has a bar of his own like them.
const THROW: Array[float] = [1.0, 1.15, 0.6, 1.0, 0.9, 0.35, 0.0, 0.0]
## How long a heavy blow keeps this type off the ground (Horde.toss), times what the blow says; the height goes with its square.
const LIFT: Array[float] = [1.0, 1.1, 0.8, 1.0, 0.95, 0.42, 0.0, 0.0]
## Stops this far from the player; 0 = close enough to touch.
const STANDOFF: Array[float] = [0.0, 0.0, 0.0, 0.0, 8.5, 0.0, 0.0, 0.0]

const KEG_RADIUS := 2.5             ## the bomber's keg
const KEG_SECONDS := 0.95
const KEG_DAMAGE := 17.0
const KEG_FRIENDLY := 9.0          ## what it does to the horde itself
const CASTER_DAMAGE := 7.0
const CASTER_REST := 3.0
