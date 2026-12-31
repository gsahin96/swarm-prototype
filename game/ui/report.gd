class_name Report
extends Control
## The table at the end of a run: everybody's build, damage, kills and gold.

const ROW := 84.0
const WIDE := 1420.0

var sim: RunSim
var slot := 0
var names: Array = []
var goals: Array[Dictionary] = []       ## objectives shown below, the fresh ones first
var fresh: Array[Dictionary] = []


func _init(run: RunSim, me: int, called: Array, reached: Array[Dictionary] = []) -> void:
	sim = run
	slot = me
	names = called
	fresh = reached
	goals = reached.slice(0, 6)
	var open := Progress.DEEDS.filter(func(d: Dictionary) -> bool: return not d["id"] in Progress.deeds)
	open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Progress.share(a) > Progress.share(b))
	for d: Dictionary in open:
		if goals.size() < 6:
			goals.append(d)
	custom_minimum_size = Vector2(WIDE, 44 + ROW * sim.players.size() + 58 + (188 if not goals.is_empty() else 0))


func _draw() -> void:
	for head: Array in [[1030, "Hasar"], [1190, "Öldürme"], [1330, "Altın"]]:
		Look.words(self, Vector2(head[0], 28), head[1], 19, Look.DIM, HORIZONTAL_ALIGNMENT_CENTER, Look.plain())
	for i in sim.players.size():
		var p := sim.players[i]
		var tone: Color = HeroInfo.LIST[p.hero]["tone"]
		var box := Rect2(0, 40 + i * ROW, WIDE, ROW - 8)
		Look.panel(self, box, 12.0, Color(0.1, 0.09, 0.06, 0.9) if i == slot and sim.players.size() > 1 else Look.PANEL, tone.darkened(0.4) if i == slot else Color(0.25, 0.24, 0.24))
		var y := box.position.y
		Look.words(self, Vector2(40, y + 50), str(p.level), 32, Look.GOLD)
		draw_texture_rect(Look.icon("hero%d" % p.hero), Rect2(76, y + 9, 58, 58), false, tone)
		Look.words(self, Vector2(150, y + 34), names[i] if i < names.size() else "", 23, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		Look.words(self, Vector2(150, y + 60), HeroInfo.LIST[p.hero]["name"], 19, tone, HORIZONTAL_ALIGNMENT_LEFT, Look.plain())
		BuildPanel.kit(self, Vector2(330, y + 14), p, 48.0, true)
		var damage := 0.0
		for n in Horde.SOURCES:
			damage += sim.horde.tally[i * Horde.SOURCES + n]
		Look.words(self, Vector2(1030, y + 47), Look.thousands(damage), 26, Look.TEXT)
		Look.words(self, Vector2(1190, y + 47), Look.thousands(p.kills), 26, Look.TEXT)
		Look.words(self, Vector2(1330, y + 47), Look.thousands(p.gold), 26, Look.GOLD)
	_best(40 + sim.players.size() * ROW + 10)
	_goals(40 + sim.players.size() * ROW + 66)


## Six objectives in two rows: name, bar, and what waits at the end.
func _goals(y: float) -> void:
	var wide := WIDE / 3.0 - 8.0
	for i in goals.size():
		var d := goals[i]
		var r := Rect2((i % 3) * (wide + 12.0), y + (i / 3) * 92.0, wide, 82)
		var done := d in fresh
		Look.panel(self, r, 10.0, Color(0.1, 0.08, 0.03, 0.92) if done else Look.PANEL, Look.GOLD if done else Look.EDGE.darkened(0.3))
		var id: StringName = d.get("open", &"")
		var won := Progress.prize(id)
		draw_texture_rect(Look.icon(won["icon"]), Rect2(r.position + Vector2(12, 15), Vector2(52, 52)), false, won["tone"])
		Look.words(self, r.position + Vector2(76, 28), d["text"], 19, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.plain())
		Look.bar(self, Rect2(r.position + Vector2(76, 40), Vector2(wide - 190, 11)), Progress.share(d), Look.GREEN if done else Color(0.3, 0.75, 0.75))
		Look.words(self, Vector2(r.end.x - 14, r.position.y + 51), "%d / %d" % [mini(int(Progress.best.get(d["stat"], 0)), int(d["need"])), d["need"]], 17, Look.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		var prize := "+%d altın" % d["gold"]
		if id != &"":
			prize = "%s   ·   %s" % [won["name"], prize]
		Look.words(self, r.position + Vector2(76, 72), prize, 17, Look.GREEN if done else Look.DIM, HORIZONTAL_ALIGNMENT_LEFT, Look.plain())


## My three strongest sources of damage.
func _best(y: float) -> void:
	var list := []
	var total := 0.0
	for id: StringName in Arsenal.LIST:
		var n := sim.horde.tally[slot * Horde.SOURCES + Arsenal.index(id)]
		total += n
		if n > 0.0 and id != &"powder":
			list.append([n, id])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var x := 4.0
	x += Look.words(self, Vector2(x, y + 30), "En çok hasar verenler:", 20, Look.DIM, HORIZONTAL_ALIGNMENT_LEFT, Look.plain()) + 18
	for e: Array in list.slice(0, 5):
		var rank := sim.players[slot].rank(e[1])
		draw_texture_rect(Look.picture(e[1], rank), Rect2(x, y + 6, 32, 32), false, Look.tone(e[1], rank))
		x += 40 + Look.words(self, Vector2(x + 40, y + 30), "%s %%%d" % [Arsenal.title(e[1], rank), roundi(100.0 * e[0] / maxf(total, 1.0))], 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, Look.plain()) + 26
