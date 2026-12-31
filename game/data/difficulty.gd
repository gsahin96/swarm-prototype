class_name Difficulty
extends RefCounted
## How hard a run is. 0 is the difficulty the horde was tuned for; each next one opens after a victory.

const NAMES: Array[String] = ["Macera", "Zor", "Kâbus"]
const TEXTS: Array[String] = ["Sürüyü tanı, gücünü kur", "Düşmanlar daha dayanıklı ve sert, altın +%60", "Hataya yer yok, altın +%150"]
const HEALTH: Array[float] = [1.0, 1.5, 2.2]
const DAMAGE: Array[float] = [1.0, 1.35, 1.75]
const ENEMIES: Array[float] = [1.0, 1.12, 1.2]
const SPEED: Array[float] = [1.0, 1.04, 1.1]
const GOLD: Array[float] = [1.0, 1.6, 2.5]
