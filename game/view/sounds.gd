class_name Sounds
extends Node
## Turns what happened in a tick into sound, and keeps the music going. Reads the rules, never changes them.
## Every file is made by tools/make_sounds.py.

const VOICES := 24
const HEARD := 24.0                 ## metres; further away is silent

## Shortest time between two of the same, in seconds. The rest wait 0.05.
const GAP := {&"hit": 0.07, &"kill": 0.06, &"gem": 0.045, &"coin": 0.07, &"hurt": 0.3, &"boom": 0.09, &"thud": 0.08, &"zap": 0.09, &"heart": 0.95, &"shoot_priest": 0.09, &"shoot_druid": 0.09, &"shoot_bard": 0.09,
		&"shoot_rocketeer": 0.065, &"gulp": 0.16, &"chime": 0.1, &"splash": 0.12, &"stone": 0.4, &"shimmer": 1.5, &"maul": 0.12, &"stomp": 0.2, &"tread": 0.2}

## Decibels, where 0 would be too loud or too soft.
const LOUD := {&"hit": -20.0, &"kill": -15.0, &"gem": -21.0, &"coin": -14.0, &"boom": -9.0, &"thud": -9.0, &"zap": -17.0, &"slice": -14.0, &"heart": -5.0, &"hurt": -5.0,
		&"shoot_mage": -18.0, &"shoot_archer": -15.0, &"shoot_warrior": -15.0, &"shoot_priest": -18.0, &"shoot_rogue": -17.0, &"shoot_barbarian": -11.0, &"shoot_necromancer": -17.0, &"shoot_shaman": -16.0, &"shoot_druid": -14.0, &"shoot_paladin": -13.0, &"shoot_monk": -17.0, &"shoot_bard": -16.0, &"shoot_bloodlord": -14.0, &"shoot_exile": -14.0, &"shoot_rocketeer": -19.0, &"shoot_warden": -14.0, &"shoot_chronist": -16.0, &"shoot_seer": -13.0, &"gulp": -13.0, &"chime": -13.0, &"splash": -11.0, &"croak": -7.0, &"chains": -9.0, &"cast": -10.0, &"leap": -9.0, &"ult": -4.0,
		&"click": -12.0, &"pick": -8.0, &"dice": -6.0, &"level": -7.0, &"bell": -8.0, &"quake": -5.0, &"roar": -3.0, &"glass": -10.0, &"storm": -6.0, &"crate": -9.0, &"stone": -5.0, &"socket": -10.0, &"unsocket": -13.0, &"shimmer": -19.0, &"maul": -7.0, &"stomp": -4.0, &"tread": -21.0, &"gather": -10.0, &"conjure": -10.0, &"meteor": -5.5}

const NEWS := {&"wave": &"surge", &"breath": &"relief", &"warlord_here": &"roar", &"boss_coming": &"quake", &"boss_here": &"roar", &"boss_furious": &"roar", &"boss_enraged": &"roar", &"boss_dead": &"success", &"doom": &"doom", &"flood": &"fire",
		&"seal_here": &"seal", &"seal_broken": &"smash", &"ring": &"warn", &"stampede": &"warn", &"tower_boon": &"tower", &"tower_task": &"tower", &"tower_trial": &"tower", &"boon": &"rise",
		&"quest_new": &"warn", &"quest_done": &"success", &"trial_done": &"success", &"quest_failed": &"failure", &"quest_cut": &"thud", &"tower_gone": &"thud", &"fountain": &"water", &"runes": &"freeze",
		&"powder": &"crate", &"trebuchet": &"warn", &"friend_down": &"down", &"back_up": &"rise", &"reborn": &"rise", &"ult_unlocked": &"level", &"warlord_dead": &"success",
		&"rite": &"gong", &"rite_done": &"success", &"rite_failed": &"failure", &"boss_angry": &"roar", &"windgate": &"gust", &"lighthouse": &"foghorn", &"clockhand": &"clockwork", &"fairyring": &"fairies", &"greatbell": &"bell"}

## Not everything that bursts is an explosion.
const BURSTS := {&"clock": &"chime", &"splash": &"splash", &"blood": &"gulp", &"gust": &"leap", &"rune": &"slice", &"ripple": &"thud"}

const TAKEN: Array[StringName] = [&"coin", &"coin", &"heal", &"magnet", &"fire", &"chest", &"crate", &"soul", &"crate", &"heal"]

static var here: Sounds             ## the one in the running game, for buttons
static var files: Dictionary[StringName, AudioStream] = {}

var voices: Array[AudioStreamPlayer] = []
var next := 0
var last: Dictionary[StringName, float] = {}
var songs: Dictionary[StringName, AudioStreamPlayer] = {}
var wanted := &"menu"
var heat := 0.0                     ## how full the screen is, brings in the drums
var clock := 0.0
var gem_pitch := 0.0
var _bolt_wait := PackedFloat32Array()
var _strikes := PackedInt32Array()
var _casts := PackedInt32Array()
var _ult_wait := PackedFloat32Array()
var _xp := 0
var hushed := false                 ## softer music while cards are on the table


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	here = self
	for called: String in ["Fx", "Music"]:
		if AudioServer.get_bus_index(called) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, called)
	var calm := AudioEffectLimiter.new()
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, calm)
	for i in VOICES:
		var v := AudioStreamPlayer.new()
		v.bus = &"Fx"
		add_child(v)
		voices.append(v)
	for called: StringName in [&"menu", &"horde", &"horde_high", &"boss"]:
		var s := AudioStreamPlayer.new()
		var music: AudioStreamOggVorbis = load("res://assets/sounds/music_%s.ogg" % called).duplicate()
		music.loop = true
		s.stream = music
		s.bus = &"Music"
		s.volume_db = -80.0
		add_child(s)
		songs[called] = s
	set_levels()


func set_levels() -> void:
	for made: Array in [[&"Fx", Progress.volume, 0.0], [&"Music", Progress.music, -9.0]]:
		var bus := AudioServer.get_bus_index(made[0])
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(float(made[1]), 0.0001)) + float(made[2]))
		AudioServer.set_bus_mute(bus, float(made[1]) <= 0.0)


## `far` in metres from the listener.
func play(what: StringName, pitch := 1.0, far := 0.0, spread := 0.05) -> void:
	if far > HEARD or clock - last.get(what, -9.0) < GAP.get(what, 0.05):
		return
	last[what] = clock
	if not files.has(what):
		files[what] = load("res://assets/sounds/%s.ogg" % what)
	var v := voices[next]
	next = (next + 1) % VOICES
	v.stream = files[what]
	v.volume_db = float(LOUD.get(what, -7.0)) - 14.0 * far / HEARD
	v.pitch_scale = pitch * randf_range(1.0 - spread, 1.0 + spread)
	v.play()


## For menus: Sounds.ui(&"click"). Silent where there is no game, as in tests.
static func ui(what: StringName) -> void:
	if is_instance_valid(here):
		here.play(what, 1.0, 0.0, 0.02)


## `ear` is whose surroundings are heard, if not my own.
func after_tick(sim: RunSim, slot: int, ear := -1) -> void:
	var me := sim.players[slot]
	var h := sim.horde
	var at := sim.players[ear].pos if ear >= 0 else me.pos
	for n in sim.news:
		if NEWS.has(n):
			play(NEWS[n], 1.0, 0.0, 0.0)
		if n == &"boss_coming":              # and the sky turns with it (Arena._weather)
			play(&"storm", 1.0, 0.0, 0.0)
	if not h.deaths.is_empty():
		play(&"kill", 1.0, at.distance_to(Vector2(h.deaths[0], h.deaths[1])), 0.14)
	if not h.hits.is_empty():
		play(&"hit", 1.0, at.distance_to(Vector2(h.hits[0], h.hits[1])), 0.18)
	_heroes(sim, at, slot)
	for made: Array in [[sim.impacts, &"meteor"], [sim.landed, &"thud"], [sim.novas, &"freeze"], [sim.leaps, &"leap"], [sim.zaps, &"zap"], [sim.cuts, &"slice"], [sim.miracles, &"holy"],
			[sim.bursts, BURSTS.get(sim.bursts[0]["kind"], &"boom") if not sim.bursts.is_empty() else &"boom"], [sim.roars, &"roar"], [sim.cracked, &"glass"]]:
		var list: Array = made[0]
		if not list.is_empty():
			var spot: Vector2 = list[0]["at"]
			play(made[1], 1.0, at.distance_to(spot), 0.1)
	for s in sim.swings:                    # an axe as big as a man sounds like one; the more it meets, the deeper
		if s.get("hits", 0) > 0:
			play(&"maul", lerpf(1.12, 0.86, clampf(float(s["hits"]) / 12.0, 0.0, 1.0)), at.distance_to(sim.players[s["slot"]].pos), 0.05)
	for b in sim.bursts:
		if b["kind"] == &"quake" and int(b["by"]) >= 0 and int(b["by"]) < sim.players.size() and sim.players[b["by"]].hero == Hero.BARBARIAN:
			play(&"stomp", 1.0, at.distance_to(b["at"]), 0.04)
	for t in sim.threads:
		if t["kind"] == &"hook":
			play(&"chains", 1.0, at.distance_to(t["at"]))
	for w in sim.warnings:
		if not w.get("rock", true):
			play(&"croak", 1.0, at.distance_to(w["at"]))
	if not sim.warnings_bell.is_empty():
		play(&"bell")
	for w in sim.peals:
		if float(w["was"]) == 0.0:          # the wave breaks loose
			play(&"quake", 1.15, at.distance_to(w["at"]))
	if not h.thuds.is_empty():
		play(&"thud", 1.3, at.distance_to(Vector2(h.thuds[0], h.thuds[1])) + 6.0, 0.2)
	if not sim.stones_fell.is_empty():      # mine rings out wherever it fell; a friend's is a small bright sound far away
		var mine := sim.stones_fell.any(func(s: Dictionary) -> bool: return s["slot"] == slot)
		play(&"stone", 1.0 if mine else 1.3, 0.0 if mine else minf(at.distance_to(sim.stones_fell[0]["at"]), 8.0) + 15.0, 0.0)
	for got in sim.taken:
		play(TAKEN[int(got["kind"])], 1.0, at.distance_to(got["at"]))
	if sim.hurt[slot] > 0.0:
		play(&"hurt")
	if me.alive and me.hp < me.max_hp * 0.3 and sim.phase == RunSim.Phase.PLAYING:
		play(&"heart", 1.0, 0.0, 0.0)
	# Crystals climb a scale while they keep coming.
	var xp := me.xp + me.level * 100000
	if xp > _xp and _xp > 0:
		gem_pitch = minf(gem_pitch + 0.02, 0.7)
		play(&"gem", 1.0 + gem_pitch, 0.0, 0.01)
	else:
		gem_pitch = maxf(gem_pitch - 0.006, 0.0)
	_xp = xp
	heat = lerpf(heat, clampf((_crowd(h) - 90.0) / 200.0, 0.0, 1.0), 0.01)
	if sim.boss and sim.victory_at == INF:
		wanted = &"boss"
	elif sim.time >= Waves.RUN_SECONDS - 3.0:
		wanted = &""
	else:
		wanted = &"horde"


static func _crowd(h: Horde) -> int:
	var n := 0
	for t in Horde.TYPES:
		n += h.count[t]
	return n


## A wait that jumped up means the thing was just used.
func _heroes(sim: RunSim, at: Vector2, slot: int) -> void:
	var n := sim.players.size()
	if _bolt_wait.size() != n:
		_bolt_wait.resize(n)
		_strikes.resize(n)
		_casts.resize(n)
		_ult_wait.resize(n)
		return
	for i in n:
		var p := sim.players[i]
		var far := at.distance_to(p.pos)
		# The barbarian lets his axe down again when nobody is left: only a swing counts.
		if p.bolt_wait > _bolt_wait[i] + 0.02 if p.hero != Hero.BARBARIAN else p.strikes > _strikes[i]:
			play(StringName("shoot_" + HeroInfo.KEYS[p.hero]), 1.0, far, 0.08)
		if p.casts > _casts[i]:
			play({Hero.BARBARIAN: &"gather", Hero.MAGE: &"conjure"}.get(p.hero, &"cast"), 1.0, far)
		if p.ult_wait > _ult_wait[i] + 2.0:
			play(&"ult", 1.0, far * 0.5, 0.0)
			if i == slot and p.tiers.slice(Stones.SLOTS).max() > 0:         # my stones in R ring softly along
				play(&"shimmer")
		_bolt_wait[i] = p.bolt_wait
		_strikes[i] = p.strikes
		_casts[i] = p.casts
		_ult_wait[i] = p.ult_wait


func _process(dt: float) -> void:
	clock += dt
	for called in songs:
		var goal := 0.0
		if called == wanted:
			goal = 0.45 if hushed else 1.0
		elif called == &"horde_high" and wanted == &"horde":
			goal = heat
		var s := songs[called]
		var now := db_to_linear(s.volume_db)
		now = move_toward(now, goal, dt * 0.8)
		s.volume_db = linear_to_db(maxf(now, 0.0001))
		if goal > 0.0 and not s.playing and called != &"horde_high":
			s.play()
			if called == &"horde":          # both layers start on the same beat
				songs[&"horde_high"].play()
		elif now <= 0.0 and s.playing and wanted != &"horde":
			s.stop()
