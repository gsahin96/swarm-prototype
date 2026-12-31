extends Node3D
## Glue: turns keys and mouse into a PlayerCommand, ticks the rules, shows the result.
## Alone the rules run here directly; in a room a HostSession or ClientSession runs them.
##
## Unattended runs, after "--": bot            a bot plays
##                              hero=<name, see HeroInfo.KEYS>  skip the menus (also for a human player)
##                              seed=<n>       fixed seed
##                              skip=<secs>    bot plays this far before the window starts drawing
##                              shots=<dir>    save a picture every `every` seconds (default 5)
##                              quit=<secs>    leave after this long
##                              slow           print every frame over 20 ms
##                              boss=<level>   start right before the boss, at this level
##                              open           every hero can be chosen, for trying them out
##                              level=<0-2>    difficulty
##                              map=<0-3>      see Maps
##                              gear=<id><rank>,...   learn these after skipping, e.g. gear=axes6,frost3
##                              quest=<0-10>   start this task or trial right away, see Quest
##                              sound          bots are silent without it
##                              tab            show what the Tab key shows
##                              god            the bot cannot die, to look at late minutes
## Rooms:                       host=<n>       open a room, start by itself when n players are in
##                              join=<code>    or <ip>:<port>:<secret>
##                              name=<text>  secret=<n>  norouter
##                              lag=<ms> jitter=<ms> loss=<percent>   make the line worse, for tests
##                              wise=<0-5>     this bot bought so much experience at the blacksmith
##                              think=<secs>   and takes this long over its cards (default 0.7)

enum Mode { SOLO, HOST, FRIEND }

const SETTINGS := "user://settings.cfg"
const REACH_SECONDS := 9.0

var mode := Mode.SOLO
var link := Link.new()
var host: HostSession
var friend: ClientSession
var sim: RunSim
var view: RunView
var hud: Hud
var team: TeamView
var overlay: Overlay
var curtain: Curtain
var sounds: Sounds
var room: RoomScreen
var layer := CanvasLayer.new()
var commands: Array[PlayerCommand] = [PlayerCommand.new()]
var my_name := "Oyuncu"
var auto_aim := false
var cast_pressed := false
var ultimate_pressed := false
var hero := Hero.MAGE
var choosing_hero := false
var user_paused := false            ## the pause menu is open; in a room the game goes on behind it
var ended := false
var my_pick := 0                    ## card chosen, sent until the rules have taken it
var pick_for := -1
var last_code := ""
var reaching := 0.0                 ## seconds spent trying to reach a room
var tries_left := 0
var ticked := true                  ## did the rules move in the last 1/60 s
var bot: Bot
var args := {}
var ran := 0.0
var next_shot := 0.0
var overlay_shot := false
var frame_ms := PackedFloat32Array()
var evolved := 0                    ## of mine, to celebrate a new one
var show_names: Array = []
var booked := true                  ## this run's gold is already in the purse


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if "progress" in args:
		Progress.path = args["progress"]
	Progress.keep = not "bot" in args
	Progress.load_all()
	Progress.all_open = "open" in args
	if "level" in args:
		Progress.level = clampi(int(args["level"]), 0, Difficulty.NAMES.size() - 1)
	if "map" in args:
		Progress.map = Maps.clean(int(args["map"]))
	_bind_keys()
	_load_settings()
	add_child(link)
	link.lag = float(args.get("lag", "0")) / 1000.0
	link.jitter = float(args.get("jitter", "0")) / 1000.0
	link.loss = float(args.get("loss", "0")) / 100.0
	link.joined.connect(_on_link_joined)
	link.left.connect(_on_link_left)
	link.failed.connect(_on_link_failed)
	link.message.connect(_on_message)
	link.door_checked.connect(_show_lobby)
	add_child(layer)
	hud = Hud.new()
	layer.add_child(hud)
	team = TeamView.new()
	layer.add_child(team)
	overlay = Overlay.new()
	layer.add_child(overlay)
	var tip := Tip.new()
	tip.hud = hud
	layer.add_child(tip)
	room = RoomScreen.new()
	layer.add_child(room)
	sounds = Sounds.new()
	add_child(sounds)
	curtain = Curtain.new()
	layer.add_child(curtain)
	overlay.picked.connect(_on_picked)
	overlay.resumed.connect(_set_paused.bind(false))
	overlay.restarted.connect(_again)
	overlay.change_hero_asked.connect(_back_to_choice)
	overlay.left_asked.connect(_to_menu)
	overlay.quit_asked.connect(_quit)
	overlay.level_asked.connect(_on_level)
	room.level_asked.connect(_on_level)
	overlay.map_asked.connect(_on_map)
	room.map_asked.connect(_on_map)
	overlay.reroll_asked.connect(func() -> void: _on_picked(RunSim.REROLL - 1))
	room.menu_asked.connect(_to_menu)
	room.quit_asked.connect(_quit)
	room.solo_asked.connect(_choose_hero)
	room.host_asked.connect(_open_room)
	room.join_asked.connect(_join)
	room.left_asked.connect(_to_menu)
	room.hero_asked.connect(_on_lobby_hero)
	room.ready_asked.connect(func() -> void: friend.set_hero(hero, not friend.ready))
	room.start_asked.connect(_start_room)
	room.name_changed.connect(func(t: String) -> void:
		my_name = Wire.clean_name(t)
		_save_settings())
	if "hero" in args:
		hero = maxi(HeroInfo.KEYS.find(args["hero"]), 0)
	if "name" in args:
		my_name = Wire.clean_name(args["name"])
	if "bot" in args:
		bot = Bot.new(int(args.get("seed", "1")) + hash(my_name) % 1000, 2.0 if "host" in args or "join" in args else 1.0)
		AudioServer.set_bus_mute(0, not "sound" in args)
		auto_aim = true
	start_run()
	if "host" in args:
		_open_room()
	elif "join" in args:
		_join(args["join"])
	elif not ("bot" in args or "hero" in args):
		_to_menu()


## Leaving halfway keeps the gold found so far.
func _bank() -> void:
	if not booked and bot == null and sim and slot() < sim.players.size():
		Progress.gold += int(me().gold)
		Progress.save_all()
	booked = true


func _quit() -> void:
	_bank()
	_leave_room()
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_bank()
		_leave_room()


func _leave_room() -> void:
	if mode == Mode.HOST and host:
		link.lag = 0.0
		link.loss = 0.0
		host.say_goodbye()
		link.flush()
	link.close()


func _load_settings() -> void:
	var f := ConfigFile.new()
	if f.load(SETTINGS) == OK:
		my_name = Wire.clean_name(str(f.get_value("player", "name", my_name)))


func _save_settings() -> void:
	var f := ConfigFile.new()
	f.set_value("player", "name", my_name)
	f.save(SETTINGS)


## Physical keys, so WASD stays in place on a Turkish Q or F layout.
func _bind_keys() -> void:
	var keys := {"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN], "move_left": [KEY_A, KEY_LEFT],
			"move_right": [KEY_D, KEY_RIGHT], "cast": [KEY_E], "ultimate": [KEY_R], "toggle_aim": [KEY_C], "pause": [KEY_ESCAPE],
			"restart": [KEY_R], "pick_1": [KEY_1], "pick_2": [KEY_2], "pick_3": [KEY_3],
			"pick_4": [KEY_4], "pick_5": [KEY_5], "pick_6": [KEY_6], "pick_7": [KEY_7], "pick_8": [KEY_8], "pick_9": [KEY_9], "details": [KEY_TAB]}
	for action: String in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(action, e)


func slot() -> int:
	return friend.slot if mode == Mode.FRIEND else 0


func me() -> PlayerState:
	return sim.players[slot()]


## A run on this computer alone.
func start_run() -> void:
	_bank()
	mode = Mode.SOLO
	var seed_value := int(args["seed"]) if "seed" in args else int(Time.get_unix_time_from_system())
	sim = RunSim.new(seed_value, [hero], [Progress.loadout()] if bot == null else [], Progress.level, Progress.map)
	if bot and not ("host" in args or "join" in args):
		for i in int(float(args.get("skip", "0")) * 60.0):
			_protect()
			sim.tick([bot.decide(sim, 0)])
			while sim.phase == RunSim.Phase.CHOOSING:
				bot.choose(sim, 0)
	if "gear" in args:
		for one: String in args["gear"].split(","):
			while me().rank(one.left(-1)) < int(one.right(1)):
				Upgrades.apply(me(), one.left(-1))
	if "boss" in args:
		_jump_to_boss(int(args["boss"]))
	if "quest" in args:
		var which := int(args["quest"])
		sim.quest = Quest.new(Quest.Family.TRIAL if which in Quest.TRIALS else Quest.Family.TASK, which, me().pos + Vector2(1.0, -2.0), sim.time)
	_show_run([my_name])


## Puts `sim` on the screen, whoever runs it.
func _show_run(names: Array) -> void:
	if view:
		view.queue_free()
	view = RunView.new(sim)
	view.local_slot = slot()
	add_child(view)
	hud.sim = sim
	hud.slot = slot()
	hud.shown_hp = me().hp
	hud.shown_boss = 1.0
	hud.toast_left = 0.0
	hud.names = names
	hud.view = view
	hud.giant_top.clear()
	hud.show()
	show_names = names
	evolved = 0
	team.sim = sim
	team.view = view
	team.slot = slot()
	team.names = names
	choosing_hero = false
	booked = false
	user_paused = false
	hud.details = false
	ended = false
	cast_pressed = false
	ultimate_pressed = false
	my_pick = 0
	pick_for = -1
	overlay.close()
	room.close()
	curtain.close()
	if sim.time < 1.0:
		curtain.start(sim, names)
		hud.talk(&"start")


func _choose_hero() -> void:
	_bank()
	room.close()
	choosing_hero = true
	_hide_run()
	overlay.show_heroes(Progress.level, Progress.opened, Progress.map, Progress.maps, hero)


func _on_map(map: int) -> void:
	Progress.map = clampi(map, 0, Progress.maps)
	_on_level(Progress.level)


func _on_level(level: int) -> void:
	Progress.level = clampi(level, 0, Progress.opened)
	Progress.save_all()
	if mode == Mode.HOST:
		_show_lobby()
	else:
		overlay.show_heroes(Progress.level, Progress.opened, Progress.map, Progress.maps, hero)


func _hide_run() -> void:
	hud.hide()
	team.sim = null
	view.show_heroes(false)
	sounds.wanted = &"menu"
	sounds.hushed = false


# --- rooms ------------------------------------------------------------------------------------

func _to_menu(notice := "") -> void:
	_bank()
	_leave_room()
	host = null
	friend = null
	mode = Mode.SOLO
	reaching = 0.0
	tries_left = 0
	overlay.close()
	choosing_hero = true
	curtain.close()
	sim = RunSim.new(1, [hero], [], 0, Progress.map)
	view.queue_free()
	view = RunView.new(sim)
	add_child(view)
	hud.sim = sim
	hud.slot = 0
	_hide_run()
	room.show_menu(my_name, notice)


func _open_room() -> void:
	if not link.open_room(not "norouter" in args):
		_to_menu("Oda kurulamadı: ağ kapısı açılamıyor.")
		return
	mode = Mode.HOST
	host = HostSession.new(my_name, hero)
	host.slots[0]["perks"] = _loadout()
	host.secret = int(args["secret"]) if "secret" in args else randi() & 0xFFFF
	host.send = link.send
	host.roster_changed.connect(_on_roster)
	_show_lobby()


func _loadout() -> Array[int]:
	var mine := Progress.loadout()
	if bot and "wise" in args:
		mine[Perks.LIST.find_custom(func(perk: Dictionary) -> bool: return perk["id"] == &"wisdom")] = clampi(int(args["wise"]), 0, 5)
	return mine


func _join(code: String) -> void:
	var to := Link.read_code(code)
	var plain := code.strip_edges().split(":")
	if to.is_empty() and plain.size() == 3 and plain[0].is_valid_ip_address():
		to = {"ip": plain[0], "port": int(plain[1]), "secret": int(plain[2])}
	if to.is_empty():
		_to_menu("Bu kod geçerli değil. 13 harf ve rakamdan oluşmalı.")
		return
	last_code = code
	mode = Mode.FRIEND
	friend = ClientSession.new()
	friend.my_name = my_name
	friend.my_hero = hero
	friend.my_perks = _loadout()
	friend.send = link.send
	friend.roster_changed.connect(_show_lobby)
	friend.started.connect(func() -> void:
		reaching = 0.0
		tries_left = 0
		hero = friend.my_hero as int
		sim = friend.sim
		_show_run(friend.names))
	friend.lobby.connect(_show_lobby)
	friend.refused.connect(func(why: String) -> void: _to_menu.call_deferred(why))
	friend.repaired.connect(func() -> void: _follow_choice())
	reaching = 0.001
	if not link.join(to["ip"], to["port"]):
		_to_menu("Bağlantı kurulamadı.")
		return
	link.set_meta("secret", to["secret"])
	room.show_wait("Odaya bağlanılıyor" if tries_left == 0 else "Bağlantı koptu, yeniden deneniyor")


func _on_link_joined(peer: int) -> void:
	if mode == Mode.FRIEND and peer == ClientSession.HOST:
		friend.hello(link.get_meta("secret"))


func _on_link_left(peer: int) -> void:
	if mode == Mode.HOST:
		var before := host.names()
		var at := host.slots.find_custom(func(s: Dictionary) -> bool: return s["peer"] == peer)
		host.dropped(peer)
		if host.running and at > 0:
			hud.say("%s oyundan ayrıldı" % before[at])
	elif mode == Mode.FRIEND:
		if friend.running and tries_left == 0:
			tries_left = 4
		_retry_or_give_up()


func _on_link_failed() -> void:
	if mode == Mode.FRIEND:
		_retry_or_give_up()


## A run under way is worth a few more attempts: the seat is kept.
func _retry_or_give_up() -> void:
	if tries_left > 1:
		tries_left -= 1
		friend.running = false
		_join.call_deferred(last_code)
	else:
		_to_menu.call_deferred("Odaya ulaşılamıyor. Oda açık mı, kod doğru mu?")


func _on_message(peer: int, bytes: PackedByteArray) -> void:
	if mode == Mode.HOST:
		host.receive(peer, bytes)
	elif mode == Mode.FRIEND:
		friend.receive(peer, bytes)


func _on_roster() -> void:
	if host.running:
		team.names = host.names()
	else:
		_show_lobby()
		if "host" in args and host.slots.size() >= int(args["host"]):
			_start_room.call_deferred()


func _show_lobby() -> void:
	if mode == Mode.HOST and not host.running:
		overlay.close()
		_hide_run()
		choosing_hero = true
		room.show_lobby(host.roster(), 0, _codes(), _door_words(), Progress.level, Progress.opened, Progress.map, Progress.maps)
	elif mode == Mode.FRIEND and not friend.running and not friend.list.is_empty():
		reaching = 0.0
		overlay.close()
		_hide_run()
		choosing_hero = true
		room.show_lobby(friend.list, friend.slot, [], "Oda sahibi başlatınca oyun açılır")


func _codes() -> Array:
	var out := []
	if link.outside != "" and link.door != Link.Door.SHARED:
		out.append([Link.make_code(link.outside, link.port, host.secret), "İnternet kodu"])
	for a in Link.home_addresses():
		out.append([Link.make_code(a[0], link.port, host.secret), a[1]])
	return out


func _door_words() -> String:
	match link.door:
		Link.Door.ASKING: return "Modeme soruluyor, internet kodu birazdan gelecek..."
		Link.Door.OPEN: return "Modem kapıyı açtı. İnternet kodunu arkadaşlarına gönder."
		Link.Door.SHARED: return "İnternet adresin başkalarıyla ortak, dışarıdan bağlanılamaz. Odayı başka biri kursun ya da ortak bir VPN kullanın."
	return "Modem kapıyı açmadı. UDP %d kapısını elle yönlendir, odayı başka biri kursun ya da ortak bir VPN kullanın." % link.port


func _on_lobby_hero(index: int) -> void:
	if index >= Hero.COUNT or not Progress.hero_open(index):
		return
	hero = index
	if mode == Mode.HOST:
		host.set_hero(index)
	elif mode == Mode.FRIEND:
		friend.set_hero(index, friend.ready)


func _start_room() -> void:
	host.level = Progress.level
	host.map = Progress.map
	host.start(int(args["seed"]) if "seed" in args else randi())
	sim = host.sim
	_show_run(host.names())


## "Play again" at the end of a run.
func _again() -> void:
	match mode:
		Mode.SOLO: start_run()
		Mode.HOST: _start_room()


func _back_to_choice() -> void:
	match mode:
		Mode.SOLO: _choose_hero()
		Mode.HOST:
			host.back_to_lobby()
			_show_lobby()


# --- input ------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not ended and not choosing_hero and sim.phase == RunSim.Phase.PLAYING:
		_set_paused(not user_paused)
	elif event.is_action_pressed("restart") and ended and not choosing_hero and mode != Mode.FRIEND:
		_again()
	elif event.is_action_pressed("toggle_aim"):
		auto_aim = not auto_aim
	elif event.is_action_pressed("cast"):
		cast_pressed = true
	elif event.is_action_pressed("ultimate"):
		ultimate_pressed = true
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			view.zoom = maxf(view.zoom - 0.06, 0.65)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			view.zoom = minf(view.zoom + 0.06, 1.35)
	if not event.is_echo() and InputMap.has_action("details") and event.is_action("details"):
		hud.details = event.is_pressed()
	for i in 9:
		if event.is_action_pressed("pick_%d" % (i + 1)):
			if curtain.visible and curtain.mode == "unlock":
				curtain.next()
			elif room.visible:
				room.key(i)
			else:
				overlay.pick(i)


func _set_paused(on: bool) -> void:
	user_paused = on
	hud.details = on
	if on:
		overlay.show_pause(hero, mode != Mode.SOLO)
	else:
		overlay.close()


func _on_picked(index: int) -> void:
	if choosing_hero:
		if index >= Hero.COUNT or not Progress.hero_open(index):
			overlay.describe(clampi(index, 0, Hero.COUNT - 1))
			sounds.play(&"thud")
			return
		hero = index
		start_run()
		return
	if index == RunSim.REROLL - 1 and me().rerolls <= 0:
		return
	my_pick = index + 1
	sounds.play(&"dice" if index == RunSim.REROLL - 1 else &"pick")
	pick_for = me().picks
	if mode == Mode.SOLO:
		sim.choose(0, index)
		my_pick = 0
	_follow_choice()


## Shows the right cards, or that others are still thinking.
func _follow_choice() -> void:
	var p := me()
	if sim.phase != RunSim.Phase.CHOOSING:
		overlay.close()
	elif p.offers.is_empty() or (my_pick > 0 and pick_for == p.picks):
		overlay.show_waiting()
	else:
		my_pick = 0
		overlay.show_offers(p, sim.choice_left if sim.players.size() > 1 else -1.0)


# --- running ----------------------------------------------------------------------------------

func _physics_process(dt: float) -> void:
	link.poll()
	ticked = false
	if reaching > 0.0:
		reaching += dt
		if reaching > REACH_SECONDS:
			reaching = 0.0
			link.close()
			_retry_or_give_up()
	match mode:
		Mode.SOLO:
			if user_paused or ended or choosing_hero or sim.phase == RunSim.Phase.CHOOSING:
				return
			_protect()
			commands[0] = _my_command()
			sim.tick(commands)
			_after_tick()
		Mode.HOST:
			if host.running:
				_protect()
				host.step(_my_command())
				_after_tick()
		Mode.FRIEND:
			if friend.running:
				friend.step(_my_command(), _after_tick)
				hud.lost_line = friend.starved > 30


var _phase_shown := RunSim.Phase.PLAYING
var _picks_shown := 0
var _ready_shown := -1
var _ready_step := -1
var stops := 0                      ## how often the cards came up, and how often somebody had less to choose than the others
var uneven := 0


func _after_tick() -> void:
	ticked = true
	_celebrate()
	if sim.phase == RunSim.Phase.CHOOSING:
		overlay.tell_time(sim.choice_left)
		var ready := sim.players.filter(func(p: PlayerState) -> bool: return p.offers.is_empty()).size()
		if ready != _ready_shown or sim.step != _ready_step:
			_ready_shown = ready
			_ready_step = sim.step
			overlay.show_ready(sim, show_names)
	if sim.phase == RunSim.Phase.PLAYING or _phase_shown == RunSim.Phase.PLAYING:
		view.after_tick()
		hud.note_hurt(sim.hurt[slot()])
		hud.announce(sim.news)
		sounds.after_tick(sim, slot())
	sounds.hushed = sim.phase == RunSim.Phase.CHOOSING
	if sim.phase == RunSim.Phase.CHOOSING and _phase_shown == RunSim.Phase.PLAYING:
		stops += 1
		uneven += int(not sim.together())
	if sim.phase == _phase_shown and me().picks == _picks_shown:
		return
	_phase_shown = sim.phase
	_picks_shown = me().picks
	match sim.phase:
		RunSim.Phase.PLAYING:
			my_pick = 0
			if not user_paused:
				overlay.close()
		RunSim.Phase.CHOOSING:
			user_paused = false
			_follow_choice()
		RunSim.Phase.LOST, RunSim.Phase.WON:
			ended = true
			booked = true
			var fresh: Array[Dictionary] = []
			if bot == null:
				fresh = Progress.finish(sim, slot())
			overlay.show_end(sim, slot(), mode, show_names, fresh)
			curtain.finish(sim)
			sounds.wanted = &""
			sounds.play(&"victory" if sim.phase == RunSim.Phase.WON else &"defeat", 1.0, 0.0, 0.0)
			if not fresh.is_empty():
				_show_unlocks(fresh)


## After the victory picture, one page per thing that was opened.
func _show_unlocks(fresh: Array[Dictionary]) -> void:
	await get_tree().create_timer(2.3).timeout
	if ended:
		sounds.play(&"chest")
		curtain.unlocks(fresh)


## A new evolution of mine gets its moment.
func _celebrate() -> void:
	var p := me()
	var mine := p.ranks.keys().filter(func(id: StringName) -> bool: return p.evolved(id))
	if mine.size() > evolved:
		var id: StringName = mine[-1]
		for k: StringName in mine:
			if not k in _known:
				id = k
		hud._tell(Arsenal.title(id, Arsenal.EVOLVED), Arsenal.words(id, Arsenal.EVOLVED))
		view.gear.pillar(p.pos, 2.4, Color(1.0, 0.8, 0.3), 1.6)
		view.effects.flash(p.pos.x, p.pos.y, 6.0, 0.8, 5.0, 0.12, sim.horde.now)
		view.effects.flash_dirty = true
	evolved = mine.size()
	_known = mine


var _known: Array = []


func _my_command() -> PlayerCommand:
	var c: PlayerCommand
	if sim.phase == RunSim.Phase.CHOOSING or not me().alive:
		c = PlayerCommand.new()
		c.auto_aim = auto_aim
	elif bot:
		c = bot.decide(sim, slot())
	elif user_paused:
		c = PlayerCommand.new()
		c.auto_aim = auto_aim
		c.aim = view.mouse_point()
	else:
		c = _read_input()
	if my_pick > 0 and pick_for == me().picks:
		c.pick = my_pick
	return c


func _jump_to_boss(level: int) -> void:
	var picker := Bot.new(1, 2.0)
	sim.time = Waves.RUN_SECONDS - 1.0
	while sim.players[0].level < level:
		sim._add_xp(sim.players[0].xp_needed())
		while sim.phase == RunSim.Phase.CHOOSING:
			picker.choose(sim, 0)
	sim.news.clear()
	sim.players[0].hp = sim.players[0].max_hp


func _protect() -> void:
	if bot and "god" in args:
		sim.players[0].hp = sim.players[0].max_hp + 1000.0


func _read_input() -> PlayerCommand:
	var c := PlayerCommand.new()
	c.move = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	c.aim = view.mouse_point()
	c.auto_aim = auto_aim
	c.cast = cast_pressed or Input.is_action_pressed("cast")
	cast_pressed = false
	c.ultimate = ultimate_pressed
	ultimate_pressed = false
	return c


func _process(dt: float) -> void:
	var held := (user_paused and mode == Mode.SOLO) or choosing_hero
	var running := not held and sim.phase == RunSim.Phase.PLAYING
	view.frozen = held
	view.lead = friend.lead() if mode == Mode.FRIEND and friend.running else Vector2.ZERO
	view.render(Engine.get_physics_interpolation_fraction() if running and ticked else 1.0, dt)
	hud.auto_aim = auto_aim
	team.details = hud.details
	if "tab" in args:
		hud.details = true
	view.aim_mark.visible = running
	if view.aim_mark.visible:
		var m := view.mouse_point()
		view.aim_mark.position = Vector3(m.x, 0.1, m.y)
	if "bot" in args:
		_unattended(dt)


func _unattended(dt: float) -> void:
	ran += dt
	if ran > 1.5:
		frame_ms.append(dt * 1000.0)
		if dt > 0.02 and "slow" in args:
			print("slow %.0f ms at %.2f, run time %.2f, phase %d, since dialog %d ms, meteors %d, script %.1f ms, gpu %.1f ms" % [dt * 1000.0, ran,
					sim.time, sim.phase, Time.get_ticks_msec() - overlay.opened_at, sim.meteors.size(),
					Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
					RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())])
	if "shots" in args and ran >= next_shot:
		next_shot = ran + float(args.get("every", "5"))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/game_%03d.png" % [args["shots"], int(sim.time)])
	if overlay.visible and not overlay_shot and "shots" in args and Time.get_ticks_msec() - overlay.opened_at > 400:
		overlay_shot = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/overlay_%d.png" % [args["shots"], sim.phase])
	if not overlay.visible:
		overlay_shot = false
	if sim.phase == RunSim.Phase.CHOOSING and overlay.cards > 0 and Time.get_ticks_msec() - overlay.opened_at > 1000.0 * float(args.get("think", "0.7")):
		_on_picked(bot.like(sim, slot()))
	if "quit" in args and ran > float(args["quit"]):
		if "join" in args and mode == Mode.SOLO:
			print("room is gone, back in the menu: ", room.page == RoomScreen.Page.MENU)
		frame_ms.sort()
		print("frames %d  median %.2f ms  p99 %.2f ms  worst %.2f ms  enemies %d  level %d  time %.0f" % [frame_ms.size(),
				frame_ms[frame_ms.size() / 2], frame_ms[int(frame_ms.size() * 0.99)], frame_ms[-1],
				sim.horde.alive, me().level, sim.time])
		if mode != Mode.SOLO:
			print("room %s: slot %d of %d, frame %d, repairs %d, delay %.0f ms, cards %d times, somebody idle %d" % [my_name, slot(), sim.players.size(),
					host.frame if host else (friend.frame if friend else -1), host.repairs if host else 0, friend.delay_ms if friend else 0.0, stops, uneven])
		_quit()
