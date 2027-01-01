class_name Party
extends RefCounted
## How the game changes with the number of players. Index = players still in the run, 1 to 5.

const MAX_PLAYERS := 5
## Living enemies and how fast they are replaced.
const ENEMIES: Array[float] = [1.0, 1.0, 1.63, 2.25, 2.8, 3.25]
## Health of common enemies.
const HEALTH: Array[float] = [1.0, 1.0, 1.9, 2.9, 3.8, 4.6]
## Friends draw enemies away from each other, so each blow has to count for more.
const DAMAGE: Array[float] = [1.0, 1.0, 1.42, 1.7, 1.92, 2.1]
## Of the knights; and of the king, where nobody else is there to hide behind.
const BOSS_HEALTH: Array[float] = [1.0, 1.0, 2.3, 3.7, 5.2, 6.8]
const KING_HEALTH: Array[float] = [1.0, 1.0, 1.7, 2.6, 3.7, 4.9]
## His blows hit everybody at once, so they need little more weight against many.
const KING_DAMAGE: Array[float] = [1.0, 1.0, 1.12, 1.2, 1.27, 1.33]
## Everybody gets all XP, so more kills must not mean faster levels for all.
const XP_SHARE: Array[float] = [1.0, 1.0, 1.6, 2.05, 2.45, 2.7]

const REVIVE_RADIUS := 2.6
const REVIVE_SECONDS := 3.0         ## one friend standing next to you; more friends are faster
const RETURN_FIRST := 20.0          ## without help you come back after this long
const RETURN_STEP := 10.0           ## longer each time
const RETURN_MAX := 60.0
const RETURN_HEALTH := 0.5
const SAFE_SECONDS := 2.0
const CHOICE_SECONDS := 20.0        ## then a card is picked for whoever is still thinking


static func pick(table: Array, players: int) -> float:
	return table[clampi(players, 1, MAX_PLAYERS)]
