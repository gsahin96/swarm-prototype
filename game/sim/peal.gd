class_name Peal
extends RefCounted
## What the Bell of Doom sends out: a wave that runs over the whole screen and throws whoever it reaches off his feet, the near
## ones furthest (Horde.hurl). No state of its own: sim.peals keeps the waves under way, `r` is how far each has come.

const RADIUS := 23.0
const SPEED := 38.0                 ## metres a second: the last ones see it coming
const FAR := 9.5                    ## how far it throws those next to it
const FAR_RIM := 5.0                ## and those it only just reaches
const PAID := 15                    ## so many of the dead leave something, once it has evolved
const PAID_COIN := 5                ## and every one of these a coin as well


static func ring(sim: RunSim, slot: int) -> void:
	var p := sim.players[slot]
	var power := sim.blow(slot)
	sim.peals.append({"id": sim.next_id(), "at": p.pos, "by": slot, "r": 0.0, "was": 0.0, "damage": float(Arsenal.stats(&"bell", p.rank(&"bell"))["damage"]) * power, "loud": sim.horde.loud,
			"evolved": p.evolved(&"bell"), "paid": 0, "struck": PackedInt32Array()})
	sim.horde.loud = false
	sim.bursts.append({"at": p.pos, "radius": 5.0, "kind": &"holy", "by": slot})


static func tick(sim: RunSim) -> void:
	for i in range(sim.peals.size() - 1, -1, -1):
		var w := sim.peals[i]
		var r: float = w["r"]
		if r >= RADIUS:
			sim.peals.remove_at(i)
			continue
		var to := minf(r + SPEED * RunSim.TICK, RADIUS)
		w["was"] = r
		w["r"] = to
		var h := sim.horde
		var from := h.deaths.size()
		var struck: PackedInt32Array = w["struck"]
		h.source = Arsenal.index(&"bell")
		h.loud = w["loud"]
		h.damage_wave(w["at"], r, to, w["damage"], lerpf(FAR, FAR_RIM, to / RADIUS), struck, w["by"])
		h.loud = false
		w["struck"] = struck
		if w["evolved"]:
			_pay(sim, w, from)


static func _pay(sim: RunSim, w: Dictionary, from: int) -> void:
	for k in range(from, sim.horde.deaths.size(), 4):
		if int(w["paid"]) >= PAID:
			return
		var at := Vector2(sim.horde.deaths[k], sim.horde.deaths[k + 1])
		sim.gems.drop(at, 5)
		if int(w["paid"]) % PAID_COIN == 0:
			sim.loot.drop(sim, Loot.COIN, at)
		w["paid"] = int(w["paid"]) + 1
