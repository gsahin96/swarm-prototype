class_name Difficulty
extends RefCounted
## How hard a run is. 0 is the difficulty the horde was tuned for; each next one opens after a victory.
## HEALTH and BLOWS count for every creature, kings included, on all three. A tenth off in 0.15.0, a tenth on again in 0.17.0
## (0.9 x 1.1), both times because the user asked for it.

const NAMES: Array[String] = ["Macera", "Zor", "Kâbus"]
const TEXTS: Array[String] = ["Sürüyü tanı, gücünü kur", "Düşmanlar daha dayanıklı ve sert, altın +%60", "Hataya yer yok, altın +%150"]
const HEALTH: Array[float] = [0.99, 1.485, 2.178]
const DAMAGE: Array[float] = [1.0, 1.35, 1.75]
const BLOWS := 0.99             ## on top of it, for what creatures do; not for lava and the rings of the trials
const ENEMIES: Array[float] = [1.0, 1.12, 1.2]
const SPEED: Array[float] = [1.0, 1.04, 1.1]
const GOLD: Array[float] = [1.0, 1.6, 2.5]
