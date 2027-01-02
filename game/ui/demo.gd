class_name Demo
extends SubViewport
## A small run nobody plays: the hero under the cursor shows his weapon, his E and his R on real enemies, first plain, then
## evolved. It has its own world and its own rules; nothing in it reaches the lobby, the network or the save file.

enum Act { WEAPON, SKILL, ULT }

const ROUND := 9.0                  ## seconds for all three
const E_AT := 2.6
const R_AT := 5.4
const FOES := 34

var sim: RunSim
var view: RunView
var hero := -1
var stones: Array[StringName] = []   ## what sits in his E and R
var clock := 0.0
var evolved := false
var act := Act.WEAPON
var _wanted := 0.0                  ## how long since somebody looked
var _carry := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	size = Vector2i(1200, 540) if Progress.rich else Vector2i(600, 270)
	own_world_3d = true
	msaa_3d = Viewport.MSAA_2X if Progress.rich else Viewport.MSAA_DISABLED
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	process_mode = Node.PROCESS_MODE_ALWAYS


## Call every frame while it is on the screen.
func watch(who: int, carried: Array[StringName] = []) -> Texture2D:
	_wanted = 0.0
	if carried != stones:                # shows what the new one does at once: E comes next
		stones = carried.duplicate()
		if sim and who == hero:
			_begin(evolved)
	if sim == null:
		_build(who)
	elif who != hero:
		_change(who)
	if render_target_update_mode == SubViewport.UPDATE_DISABLED:
		render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return get_texture()


func _build(who: int) -> void:
	hero = who
	sim = RunSim.new(9, [who])
	view = RunView.new(sim)
	var hour := Arena.forced_hour
	Arena.forced_hour = 0               # heroes are best seen by day
	add_child(view)
	Arena.forced_hour = hour
	view.weight.hushed = true             # no footsteps in the lobby
	view.zoom = 0.52
	view.aim_mark.hide()
	_begin(false)


func _change(who: int) -> void:
	hero = who
	view.heroes[0].free()
	view.heroes[0] = HeroView.new(who)
	view.add_child(view.heroes[0])
	_begin(false)


## The hero as he starts a run, with everything he left on the ground gone.
func _begin(strong: bool) -> void:
	evolved = strong
	clock = 0.0
	var tiers := {}
	for id in stones:
		if id != &"":
			tiers[id] = maxi(Stones.tier_of(Progress.copies(id)), 1)
	var fresh := RunSim.new(9, [hero], [Perks.pack([], Array(Perks.LOCKS), tiers, stones)])
	var p := fresh.players[0]
	p.pos = Vector2(7, 8)
	p.prev_pos = p.pos
	p.level = PlayerState.ULT_LEVEL
	p.max_hp = 1e6
	p.hp = 1e6
	for id: StringName in [Arsenal.HERO_WEAPON[hero], Arsenal.HERO_SKILL[hero], Arsenal.HERO_ULT[hero]]:
		while p.rank(id) < (Arsenal.EVOLVED if strong else 2):
			Upgrades.apply(p, id)
	sim.players = fresh.players
	sim.horde.forged.fill(0.0)           # his stones are written into the horde's table anew
	view.heroes[0].motion._casts = p.casts
	for left: Array in [sim.meteors, sim.rains, sim.zones, sim.fuses, sim.hammers, sim.later, sim.strikes, sim.pets, sim.riders, sim.echoes, sim.peals]:
		left.clear()
	sim.bolts.count = 0
	sim.shots.count = 0
	sim.gems.count = 0
	sim.gems.dirty = true
	sim.loot.items.clear()
	sim.loot.next_crate = INF
	sim.tides = false
	sim.next_elite = INF
	sim.next_quest = Waves.TOWERS.size()
	sim.next_formation = Waves.FORMATIONS.size()
	sim.structure.next_powder = INF


func _process(dt: float) -> void:
	if sim == null:
		return
	_wanted += dt
	if _wanted > 0.25:
		render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_carry = minf(_carry + dt, RunSim.TICK * 5.0)
	while _carry >= RunSim.TICK:
		_carry -= RunSim.TICK
		_tick()
	view.render(_carry / RunSim.TICK, dt)


func _tick() -> void:
	clock += RunSim.TICK
	if clock >= ROUND:
		if sim.time > 240.0:                 # long before a king would come
			view.free()
			_build(hero)
		_begin(not evolved)
	act = Act.WEAPON if clock < E_AT - 0.15 else (Act.SKILL if clock < R_AT - 0.15 else Act.ULT)
	var p := sim.players[0]
	var c := PlayerCommand.new()
	c.auto_aim = true
	c.move = Vector2.from_angle(clock * 0.7) * 0.55
	var near := sim.horde.nearest(p.pos, 14.0)
	c.aim = Vector2(sim.horde.px[near], sim.horde.pz[near]) if near >= 0 else p.pos + Vector2(4, 1)
	c.cast = absf(clock - E_AT) < 0.03 or absf(clock - E_AT - 1.3) < 0.03
	c.ultimate = absf(clock - R_AT) < 0.03
	if clock < E_AT:
		p.skill_wait = 0.0
	if clock < R_AT:
		p.ult_wait = 0.0
	if absf(clock - E_AT - 1.3) < 0.03:
		p.skill_wait = 0.0
	# Always about as many around him, a little further out where nobody sees them come.
	for i in mini(FOES - sim.horde.alive, 2):
		var type: int = [EnemyTypes.GRUNT, EnemyTypes.GRUNT, EnemyTypes.RUNNER, EnemyTypes.GRUNT, EnemyTypes.BRUTE][_rng.randi() % 5]
		sim.horde.spawn(type, p.pos + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(9.0, 14.0), 46.0 if type != EnemyTypes.BRUTE else 160.0)
	sim.spawn_budget = -1e9
	sim.guide = Vector2(40, 40)
	sim.guide_was = sim.guide
	sim.guide_goal = sim.guide
	p.xp = 0
	p.hp = p.max_hp
	sim.tick([c])
	view.after_tick()
