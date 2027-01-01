class_name Sides
extends RefCounted
## Who is who by colour. What an enemy does is red and nothing else is: our own effects, those of the map's helpers and every
## circle that is good to stand in are yellow, green, blue, turquoise or violet. `tests/test_motion.gd` holds all of it to this.
##
## And whose effects stay off my screen: on Tab every friend has a switch. A matter of this screen alone, the rules and the
## other computers never hear of it.

const FOE := Color(1.0, 0.04, 0.1)

static var _asked := {}         ## "name/hero" -> true. A friend who comes back as another hero is seen again

var off := {}                   ## slot -> true
var eye := 0                    ## whose surroundings I see: whoever I watch I see with everything he does
var _keys: Array[String] = []


## Called when a run begins: what I chose in the last one still counts, for the same friend with the same hero.
func recall(names: Array, players: Array[PlayerState]) -> void:
	_keys.clear()
	off.clear()
	for i in players.size():
		_keys.append("%s/%d" % [names[i] if i < names.size() else i, players[i].hero])
		if _asked.has(_keys[i]):
			off[i] = true


func turn(slot: int) -> void:
	var on := off.has(slot)
	if on:
		off.erase(slot)
	else:
		off[slot] = true
	if slot < _keys.size():
		if on:
			_asked.erase(_keys[slot])
		else:
			_asked[_keys[slot]] = true


func hides(by: int) -> bool:
	return off.has(by) and by != eye


## How many of these things that happened I get to see.
func seen(list: Array[Dictionary]) -> int:
	if off.is_empty():
		return list.size()
	var n := 0
	for e in list:
		n += int(not hides(e["by"]))
	return n


## A colour that only an enemy may have: from crimson to the red of glowing iron.
static func is_red(c: Color) -> bool:
	return c.v > 0.3 and c.s > 0.45 and (c.h < 0.075 or c.h > 0.91)


## One that nobody takes for red: pale, dark, or from amber over green and blue to violet.
static func is_ours(c: Color) -> bool:
	return c.v < 0.2 or c.s < 0.36 or (c.h > 0.105 and c.h < 0.76)
