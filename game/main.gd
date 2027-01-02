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
##                              light          light pictures, as with the switch in the lobby
##                              hour=<0-2>     time of day: day, evening, night; otherwise it follows the seed
##                              update=<address>  where releases lie, for tests (1 = the real place, also for bots)
##                              level=<0-2>    difficulty
##                              map=<0-3>      see Maps
##                              gear=<id><rank>,...   learn these after skipping, e.g. gear=axes6,frost3
##                              quest=<0-10>   start this task or trial right away, see Quest
##                              sound          bots are silent without it
##                              tab            show what the Tab key shows
##                              point=<x>,<y>  the cursor as the explanations see it, for pictures of them
##                              god            the bot cannot die, to look at late minutes
## Rooms:                       host=<n>       open a room, start by itself when n players are in
##                              join=<code>    or <ip>:<port>:<secret>, or "find": the room of whose=<name> (Ev) on this computer
##                              share          the room can be found, but only from this computer
##                              rounds=<n>     play this many runs in the same room, with some shopping in between
##                              idle           stands still, to lose soon
##                              name=<text>  secret=<n>  norouter  port=<n>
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
var tip: Tip
var updater: Updater
var curtain: Curtain
var ask: Ask
var sounds: Sounds
var room: RoomScreen
var layer := CanvasLayer.new()
var commands: Array[PlayerCommand] = [PlayerCommand.new()]
var my_name := "Oyuncu"
var auto_aim := false
var cast_pressed := false
var ultimate_pressed := false
var hero := Hero.MAGE
var in_lobby := false
var seat := 0                       ## my place in `sim`; the place in the room may change between runs
var user_paused := false            ## the pause menu is open; in a room the game goes on behind it
var ended := false
var my_pick := 0                    ## card chosen, sent until the rules have taken it
var pick_for := -1
var last_room := {}                 ## ip, port, secret and the name I had there, to come back to
var beacon := Beacon.new()
var sharing := false                ## friends may see my room, remembered for the next time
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
var rounds := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if "progress" in args:
		Progress.path = args["progress"]
	Progress.keep = not "bot" in args
	Progress.load_all()
	Progress.all_open = "open" in args
	if "light" in args:
		Progress.rich = false
	Quality.apply(get_viewport())
	if "hour" in args:
		Arena.forced_hour = int(args["hour"])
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
	link.first = int(args.get("port", str(Link.PORT)))
	link.joined.connect(_on_link_joined)
	link.left.connect(_on_link_left)
	link.failed.connect(_on_link_failed)
	link.message.connect(_on_message)
	link.door_checked.connect(_update_room)
	add_child(beacon)
	beacon.invited.connect(_on_called)
	add_child(layer)
	hud = Hud.new()
	layer.add_child(hud)
	team = TeamView.new()
	layer.add_child(team)
	overlay = Overlay.new()
	layer.add_child(overlay)
	tip = Tip.new()
	tip.hud = hud
	layer.add_child(tip)
	room = RoomScreen.new()
	layer.add_child(room)
	sounds = Sounds.new()
	add_child(sounds)
	curtain = Curtain.new()
	layer.add_child(curtain)
	ask = Ask.new()
	layer.add_child(ask)
	get_tree().auto_accept_quit = false       # the cross of the window asks as well, see _notification
	overlay.picked.connect(_on_picked)
	overlay.resumed.connect(_set_paused.bind(false))
	overlay.restarted.connect(_start)
	overlay.lobby_asked.connect(_break_off)
	overlay.left_asked.connect(_leave_party)
	overlay.reroll_asked.connect(func() -> void: _on_picked(RunSim.REROLL - 1))
	room.beacon = beacon
	updater = Updater.new()
	add_child(updater)
	room.updater = updater
	updater.found.connect(_on_newer)
	updater.finished.connect(_on_updated)
	room.update_asked.connect(_update)
	room.start_asked.connect(_start)
	room.ready_asked.connect(func() -> void: friend.set_hero(hero, Wire.Seat.CHOOSING if friend.state == Wire.Seat.READY else Wire.Seat.READY))
	room.again_asked.connect(_to_lobby)
	room.leave_asked.connect(_if_sure.bind(_leave_party))
	room.quit_asked.connect(_ask_quit)
	room.hero_asked.connect(_on_hero)
	room.level_asked.connect(func(n: int) -> void: _on_place(Progress.map, n))
	room.map_asked.connect(func(n: int) -> void: _on_place(n, Progress.level))
	room.open_asked.connect(_on_open)
	room.join_asked.connect(_join)
	room.room_asked.connect(func(found: Dictionary) -> void: _join_at(found["ip"], found["port"], found["secret"]))
	room.call_asked.connect(beacon.call_in)
	room.bought.connect(_send_perks)
	room.page_changed.connect(_sync_state)
	room.name_changed.connect(func(t: String) -> void:
		my_name = Wire.clean_name(t)
		if mode == Mode.HOST:
			host.slots[0]["name"] = my_name
		_save_settings()
		_update_room())
	if not Progress.hero_open(hero):
		hero = Hero.MAGE
	if "hero" in args:
		hero = maxi(HeroInfo.KEYS.find(args["hero"]), 0)
	if "name" in args:
		my_name = Wire.clean_name(args["name"])
	if "bot" in args:
		bot = Bot.new(int(args.get("seed", "1")) + hash(my_name) % 1000, 2.0 if "host" in args or "join" in args else 1.0)
		AudioServer.set_bus_mute(0, not "sound" in args)
		auto_aim = true
		sharing = "share" in args
		beacon.only_here = true
	room.name_box.text = my_name
	sim = RunSim.new(1, [hero])
	if ("bot" in args or "hero" in args) and not ("host" in args or "join" in args):
		start_run()
		return
	_to_lobby()
	if Updater.wanted(args):
		if str(args.get("update", "1")) != "1":
			updater.home = args["update"]
		if args.get("updated", "") == Wire.version():
			room.tell_all("Oyun güncellendi. Sürüm: %s" % Wire.version())
		updater.tidy()
		updater.check()
	if "join" in args and args["join"] != "find":
		_join(args["join"])
	elif "host" in args or sharing:
		_open_room()


# --- a newer version ----------------------------------------------------------------------------

## Brought at once to whoever has just opened the game; nobody is taken out of a party or away from a page. After an
## update that changed nothing (a wrong release) it waits to be asked.
func _on_newer() -> void:
	if in_lobby and _alone() and room.page == RoomScreen.Page.LOBBY and not "updated" in args and not updater.newer in _put_off:
		_update()


var _put_off: Array[String] = []


func _update() -> void:
	if updater.state == Updater.State.READY:
		_on_updated()
	elif in_lobby:
		_put_off.append(updater.newer)        # once is enough without being asked
		room.go(RoomScreen.Page.UPDATE)
		updater.fetch()


## The new one lies in place. Whoever is with friends by now stays; the next start brings it.
func _on_updated() -> void:
	if not in_lobby or not _alone():
		if room.page == RoomScreen.Page.UPDATE:
			room.go(RoomScreen.Page.LOBBY)
		room.tell_all("Yeni sürüm hazır. Oyunu kapatıp açınca gelir.")
		return
	await get_tree().create_timer(0.8).timeout
	if updater.start_again():
		_quit()
	else:
		room.tell_all("Yeni sürüm yerinde. Oyunu kapatıp yeniden aç.")
		room.go(RoomScreen.Page.LOBBY)


## Now and then in the lobby, sooner if a friend's room is already newer.
func _look_for_newer() -> void:
	if in_lobby and Updater.wanted(args):
		updater.check(60.0 if beacon.rooms.any(func(r: Dictionary) -> bool: return Updater.is_newer(r["version"], Wire.version())) else 900.0)


var finds_due: Array[Dictionary] = []        ## stones that were found and not shown yet


## Leaving halfway keeps the gold and the stones found so far.
func _bank() -> void:
	if not booked and bot == null and sim and seat < sim.players.size():
		if sim.time >= Past.LEAST:
			Progress.remember(Past.note(sim, seat, show_names))
		Progress.take_home(sim, seat)
		finds_due.append_array(Progress.found)
		Progress.save_all()
	booked = true


## One careless click must not end the evening.
func _ask_quit() -> void:
	var more := ""
	if not in_lobby and not ended:
		more = "Bu tur yarıda kalır. Bulduğun altın ve taşlar senindir."
		if _alone() and sim.phase == RunSim.Phase.PLAYING and not user_paused:
			_set_paused(true)
	elif mode == Mode.HOST and host.slots.size() > 1:
		more = "Odayı sen kurdun: arkadaşların için de kapanır."
	room.name_box.release_focus()
	ask.ask("Oyundan çıkmak istediğine emin misin?", more, "Oyundan çık", _quit)


func _quit() -> void:
	_bank()
	_leave_room()
	get_tree().quit()


func _exit_tree() -> void:
	Pointer.set_fighting(false, 0.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if bot or ask == null or ask.visible:       # whoever closes it twice means it
			_quit()
		else:
			_ask_quit()


func _leave_room() -> void:
	var was := mode
	mode = Mode.SOLO                 # what the closing line still says is no longer our business
	if was == Mode.HOST and host:
		link.lag = 0.0
		link.loss = 0.0
		host.say_goodbye()
		link.flush()
	link.close()


func _load_settings() -> void:
	if Progress.path != "user://progress.cfg":       # tests know nothing of whoever plays here
		return
	var f := ConfigFile.new()
	if f.load(SETTINGS) == OK:
		my_name = Wire.clean_name(str(f.get_value("player", "name", my_name)))
		hero = clampi(int(f.get_value("player", "hero", 0)), 0, Hero.COUNT - 1)
		sharing = bool(f.get_value("player", "open", false))
		for ip: Variant in f.get_value("friends", "known", []):
			if ip is String and Beacon.near(ip) and beacon.known.size() < 8:
				beacon.known.append(ip)


func _save_settings() -> void:
	if "bot" in args or Progress.path != "user://progress.cfg":
		return
	var f := ConfigFile.new()
	f.set_value("player", "name", my_name)
	f.set_value("player", "hero", hero)
	f.set_value("player", "open", sharing)
	f.set_value("friends", "known", Array(beacon.known))
	f.save(SETTINGS)


## Physical keys, so WASD stays in place on a Turkish Q or F layout.
func _bind_keys() -> void:
	var keys := {"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN], "move_left": [KEY_A, KEY_LEFT],
			"move_right": [KEY_D, KEY_RIGHT], "cast": [KEY_E], "ultimate": [KEY_R], "toggle_aim": [KEY_C], "pause": [KEY_ESCAPE],
			"restart": [KEY_R], "pick_1": [KEY_1], "pick_2": [KEY_2], "pick_3": [KEY_3],
			"pick_4": [KEY_4], "pick_5": [KEY_5], "pick_6": [KEY_6], "pick_7": [KEY_7], "pick_8": [KEY_8], "pick_9": [KEY_9], "details": [KEY_TAB], "confirm": [KEY_ENTER, KEY_KP_ENTER]}
	for action: String in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(action, e)


func me() -> PlayerState:
	return sim.players[seat]


## Nobody else would have to wait for me.
func _alone() -> bool:
	return mode == Mode.SOLO or (mode == Mode.HOST and host.slots.size() == 1)


## A run on this computer alone.
func start_run() -> void:
	_bank()
	mode = Mode.SOLO
	seat = 0
	var seed_value := int(args["seed"]) if "seed" in args else int(Time.get_unix_time_from_system())
	sim = RunSim.new(seed_value, [hero], [_loadout()] if bot == null or "stones" in args else [], Progress.level, Progress.map)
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
	if "boss" in args and mode != Mode.SOLO:          # a room of testers: everybody makes the same jump before the first tick
		_jump_to_boss(int(args["boss"]))
	if view:
		view.queue_free()
	seat = friend.slot if mode == Mode.FRIEND else 0
	view = RunView.new(sim)
	view.local_slot = seat
	add_child(view)
	hud.sim = sim
	hud.slot = seat
	hud.shown_hp = me().hp
	hud.shown_boss = {}
	hud.toast_left = 0.0
	hud.names = names
	hud.view = view
	view.sides.recall(names, sim.players)
	hud.giant_top.clear()
	hud.show()
	show_names = names
	evolved = 0
	team.sim = sim
	team.view = view
	team.slot = seat
	team.names = names
	in_lobby = false
	booked = false
	user_paused = false
	hud.details = false
	ended = false
	cast_pressed = false
	ultimate_pressed = false
	my_pick = 0
	pick_for = -1
	_phase_shown = RunSim.Phase.PLAYING
	overlay.close()
	room.close()
	curtain.close()
	if sim.time < 1.0:
		curtain.start(sim, names)
		hud.talk(&"start")


func _hide_run() -> void:
	hud.hide()
	team.sim = null
	if view:
		view.hide()
	sounds.wanted = &"menu"
	sounds.hushed = false


# --- the lobby and the room ---------------------------------------------------------------------
# There is one lobby. Alone it is just mine; opened, friends see it and walk in. Runs start from it and end in it, and
# nothing in between (results, blacksmith, objectives, another hero) breaks the party up.

## Where everybody goes between runs. Whoever is in the room stays in it.
func _to_lobby(notice := "") -> void:
	_bank()
	_send_perks()                        # the stones of a run that was broken off
	in_lobby = true
	ended = false
	user_paused = false
	overlay.close()
	curtain.close()
	_hide_run()
	_update_room()
	if notice != "":
		room.tell_all(notice)
	room.go(RoomScreen.Page.LOBBY)
	if bot == null and not finds_due.is_empty():
		sounds.play(&"chest")
		curtain.show_finds(finds_due, [] as Array[Dictionary])
		finds_due = []


## Alone again: my own friends, if any, are told that the room is closed.
func _leave_party(notice := "") -> void:
	_bank()
	_leave_room()
	host = null
	friend = null
	mode = Mode.SOLO
	reaching = 0.0
	tries_left = 0
	beacon.hide_room()
	_to_lobby(notice)
	if sharing:
		_open_room()


var _sure_until := 0


## The host takes the room along, so with friends inside one careless click is not enough.
func _if_sure(action: Callable) -> void:
	if mode == Mode.HOST and host.slots.size() > 1 and Time.get_ticks_msec() > _sure_until:
		_sure_until = Time.get_ticks_msec() + 5000
		room.tell_all("Sen çıkarsan oda herkese kapanır. Eminsen bir daha bas.")
		return
	action.call()


func _open_room() -> void:
	if not link.open_room(not "norouter" in args):
		room.tell_all("Oda açılamadı: ağ kapısı meşgul. Oyun iki kez açık olabilir.")
		sharing = false
		return
	mode = Mode.HOST
	host = HostSession.new(my_name, hero)
	host.slots[0]["perks"] = _loadout()
	host.map = Progress.map
	host.level = Progress.level
	host.secret = int(args["secret"]) if "secret" in args else randi() & 0xFFFF
	host.send = link.send
	host.roster_changed.connect(_on_roster)
	_update_room()
	_show_beacon()


## The switch at the right. Closing hides the room from friends who are not in it; those inside may stay.
func _on_open(on: bool) -> void:
	sharing = on
	if on and mode == Mode.SOLO:
		_open_room()
	elif not on:
		beacon.hide_room()
		if mode == Mode.HOST and host.slots.size() == 1:
			_leave_room()
			host = null
			mode = Mode.SOLO
	_save_settings()
	_update_room()


## What friends read about my room.
func _show_beacon() -> void:
	if mode != Mode.HOST or not sharing:
		return
	var here := host.slots.filter(func(s: Dictionary) -> bool: return not s["away"])
	var away := host.slots.filter(func(s: Dictionary) -> bool: return s["away"])
	var playing := host.running and not host.over()
	beacon.show_room({"port": link.port, "secret": host.secret, "players": here.size() if not playing else host.slots.size(), "running": playing, "seconds": host.sim.time if playing else 0.0,
			"map": host.map, "level": host.level, "names": here.map(func(s: Dictionary) -> String: return s["name"]), "seats": away.map(func(s: Dictionary) -> String: return s["name"])})


## A friend asks me into his room.
func _on_called(found: Dictionary) -> void:
	if in_lobby and found["same"] and not (mode == Mode.HOST and host.slots.size() > 1) and not (mode == Mode.FRIEND and int(last_room.get("secret", -1)) == int(found["secret"])):
		room.calling = found
		sounds.play(&"bell")


func _loadout() -> Array[int]:
	var mine := Progress.loadout(hero)
	if bot and "stones" in args:                # a bot with every stone of this tier
		var tiers := {}
		for id in Stones.KEYS:
			tiers[id] = clampi(int(args["stones"]), 0, Stones.TIERS)
		mine = Perks.pack(Progress.perks, Array(Perks.LOCKS), tiers, Stones.suggest(hero, tiers))
	if bot and "wise" in args:
		mine[Perks.LIST.find_custom(func(perk: Dictionary) -> bool: return perk["id"] == &"wisdom")] = clampi(int(args["wise"]), 0, 5)
	return mine


## The room must know what I bought and unlocked before the next run starts.
func _send_perks() -> void:
	if mode == Mode.HOST:
		host.slots[0]["perks"] = _loadout()
	elif mode == Mode.FRIEND and not friend.list.is_empty():
		friend.set_perks(_loadout())


func _join(code: String) -> void:
	var to := Link.read_code(code)
	var plain := code.strip_edges().split(":")
	if to.is_empty() and plain.size() == 3 and plain[0].is_valid_ip_address():
		to = {"ip": plain[0], "port": int(plain[1]), "secret": int(plain[2])}
	if to.is_empty():
		room.tell_all("Bu kod geçerli değil. 13 harf ve rakamdan oluşmalı.")
		return
	_join_at(to["ip"], to["port"], to["secret"])


func _join_at(ip: String, port: int, secret: int) -> void:
	if mode == Mode.HOST:
		_leave_room()
		host = null
		beacon.hide_room()
	var called: String = last_room["name"] if last_room.get("secret", -1) == secret and last_room.get("mine", "") == my_name else my_name
	last_room = {"ip": ip, "port": port, "secret": secret, "name": called, "mine": my_name}
	mode = Mode.FRIEND
	friend = ClientSession.new()
	friend.my_name = called
	friend.my_hero = hero
	friend.my_perks = _loadout()
	friend.send = link.send
	friend.roster_changed.connect(_on_seated)
	friend.started.connect(func() -> void:
		reaching = 0.0
		tries_left = 0
		hero = friend.my_hero as int
		sim = friend.sim
		_show_run(friend.names))
	friend.lobby.connect(func() -> void: _to_lobby("Oda sahibi turu bitirdi"))
	friend.refused.connect(func(why: String) -> void: _leave_party.call_deferred(why))
	friend.repaired.connect(func() -> void:
		_follow_choice()
		if friend.over():
			_after_tick())
	reaching = 0.001
	if not link.join(ip, port):
		_leave_party("Bağlantı kurulamadı.")
		return
	link.set_meta("secret", secret)
	if in_lobby:
		room.show_wait("Odaya bağlanılıyor" if tries_left == 0 else "Bağlantı koptu, yeniden deneniyor")
	else:
		hud.say("Bağlantı koptu, yeniden deneniyor")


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
	elif mode == Mode.FRIEND and not friend.sent_away:
		if tries_left == 0 and (friend.running or not friend.list.is_empty()):
			tries_left = 4
		_retry_or_give_up()


func _on_link_failed() -> void:
	if mode == Mode.FRIEND and not friend.sent_away:
		_retry_or_give_up()


## Whoever was in the room gets a few more attempts: a run under way keeps the seat, and a party is worth it too.
func _retry_or_give_up() -> void:
	if tries_left > 1:
		tries_left -= 1
		friend.running = false
		_join_at.call_deferred(last_room["ip"], last_room["port"], last_room["secret"])
	else:
		_leave_party.call_deferred("Odaya ulaşılamıyor. Oda açık mı, kod doğru mu?")


func _on_message(peer: int, bytes: PackedByteArray) -> void:
	if mode == Mode.HOST:
		host.receive(peer, bytes)
	elif mode == Mode.FRIEND:
		friend.receive(peer, bytes)


## The host's list of players changed.
func _on_roster() -> void:
	if host.running:
		team.names = host.names()
		return
	_update_room()
	_sync_state()
	if "host" in args and in_lobby and host.slots.size() >= int(args["host"]) and rounds < int(args.get("rounds", "1")) and (rounds == 0 or host.waiting_for() == 0):
		rounds += 1
		_start.call_deferred()


## The same for a friend; the first one means that he is in.
func _on_seated() -> void:
	reaching = 0.0
	tries_left = 0
	last_room["name"] = friend.my_name
	if Beacon.near(last_room["ip"]) and last_room["ip"] != "127.0.0.1" and not last_room["ip"] in beacon.known:
		beacon.known.insert(0, last_room["ip"])
		beacon.known = beacon.known.slice(0, 8)
		_save_settings()
	_update_room()
	if room.page == RoomScreen.Page.WAIT:
		room.go(RoomScreen.Page.LOBBY)
	elif not in_lobby and not ended and (friend.sim == null or not friend.over()):
		_to_lobby()                      # came back to a room whose run is over by now
	_send_perks()                        # what the last run opened, also when the line was broken in between
	_sync_state()


var _seen_names: Array = []
var _seen_room := -1


## Shows the lobby as it is now, whatever page is open on top of it.
func _update_room() -> void:
	room.party = mode != Mode.SOLO
	room.hosting = mode != Mode.FRIEND
	room.open = mode == Mode.HOST and sharing
	room.opened = Progress.opened
	room.maps = Progress.maps
	room.map = Progress.map
	room.level = Progress.level
	room.me = 0
	room.codes = []
	room.door = ""
	if mode == Mode.HOST:
		room.seats = host.roster()
		room.codes = _codes()
		room.door = _door_words()
	elif mode == Mode.FRIEND and not friend.list.is_empty():
		room.seats = friend.list
		room.me = friend.slot
		room.map = friend.map
		room.level = friend.level
	else:
		room.seats = [{"name": my_name, "hero": hero, "state": Wire.Seat.CHOOSING}]
	var names := room.seats.map(func(w: Dictionary) -> String: return w["name"])
	var here := host.secret if mode == Mode.HOST else int(last_room.get("secret", -1)) if mode == Mode.FRIEND else -1
	if here >= 0 and here == _seen_room and (names.size() > 1 or _seen_names.size() > 1):
		for n: String in names:
			if not n in _seen_names:
				room.say_who("%s odaya girdi" % n)
				sounds.play(&"rise")
		for n: String in _seen_names:
			if not n in names:
				room.say_who("%s odadan çıktı" % n)
	_seen_names = names
	_seen_room = here if mode != Mode.FRIEND or not friend.list.is_empty() else -1


## Tells the room what I am doing: choosing, ready, at the blacksmith, or still reading my results.
func _sync_state() -> void:
	if not in_lobby and not ended:
		return
	var to := Wire.Seat.CHOOSING
	if ended:
		to = Wire.Seat.REPORT
	elif room.page == RoomScreen.Page.SMITH:
		to = Wire.Seat.SMITH
	if mode == Mode.FRIEND and not friend.list.is_empty() and not friend.running:
		if friend.state != to and not (to == Wire.Seat.CHOOSING and friend.state == Wire.Seat.READY):
			friend.set_hero(hero, to)
	elif mode == Mode.HOST and not host.running and host.slots[0]["state"] != to:
		host.set_state(to)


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


func _on_hero(index: int) -> void:
	if index >= Hero.COUNT or not Progress.hero_open(index):
		return
	hero = index
	if mode == Mode.HOST:
		host.set_hero(index)
	elif mode == Mode.FRIEND and not friend.list.is_empty():
		friend.set_hero(index, friend.state)
	_send_perks()                               # every hero has stones of his own
	_save_settings()
	_update_room()


func _on_place(map: int, level: int) -> void:
	Progress.map = map if Maps.open(map, Progress.maps) else 0
	Progress.level = clampi(level, 0, Progress.opened)
	Progress.save_all()
	if mode == Mode.HOST:
		host.set_place(Progress.map, Progress.level)
	_update_room()


## Starts a run for everybody who is here, also straight from the results of the last one.
func _start() -> void:
	if mode == Mode.FRIEND:
		return
	_bank()
	if mode == Mode.SOLO:
		start_run()
		return
	host.slots[0]["perks"] = _loadout()
	host.level = Progress.level
	host.map = Progress.map
	host.start(int(args["seed"]) + rounds if "seed" in args else randi())
	sim = host.sim
	_show_run(host.names())


## Out of a run that is not over yet; the host takes everybody along.
func _break_off() -> void:
	if mode == Mode.HOST:
		host.back_to_lobby()
	_to_lobby()


# --- input ------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if ask.visible:
		if event.is_action_pressed("pause"):
			ask.hide()
		elif event.is_action_pressed("confirm"):
			ask.agree()
		return
	if curtain.waiting() and (event.is_action_pressed("pause") or event.is_action_pressed("confirm")):
		curtain.on()
		return
	if event.is_action_pressed("pause") and room.visible:
		room.back()
	elif event.is_action_pressed("pause") and not ended and sim.phase == RunSim.Phase.PLAYING:
		_set_paused(not user_paused)
	elif event.is_action_pressed("confirm") and room.visible and not curtain.visible:
		room.confirm()
	elif event.is_action_pressed("restart") and ended and room.visible:
		_start()
	elif event.is_action_pressed("toggle_aim"):
		auto_aim = not auto_aim
	elif event.is_action_pressed("cast"):
		cast_pressed = true
	elif event.is_action_pressed("ultimate"):
		ultimate_pressed = true
	elif event is InputEventMouseButton and event.pressed and not room.visible:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			view.zoom = maxf(view.zoom - 0.06, 0.65)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			view.zoom = minf(view.zoom + 0.06, 1.35)
		elif event.button_index == MOUSE_BUTTON_LEFT and hud.details and _switch_under() >= 0:
			view.sides.turn(_switch_under())
		elif event.button_index == MOUSE_BUTTON_LEFT and not user_paused:
			view.watch_next()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			view.watch_me()
	if not event.is_echo() and InputMap.has_action("details") and event.is_action("details"):
		hud.details = event.is_pressed()
	for i in 9:
		if event.is_action_pressed("pick_%d" % (i + 1)):
			if curtain.waiting():
				curtain.on()
			elif room.visible:
				room.key(i)
			elif hud.details and sim.phase == RunSim.Phase.PLAYING:       # Tab and the number on a friend's switch
				var friends := BuildPanel.others(sim, seat)
				if i < friends.size():
					view.sides.turn(friends[i])
			else:
				overlay.pick(i)


## On Tab: the friend whose effects the click under the cursor turns off or on, or -1.
func _switch_under() -> int:
	return BuildPanel.switch_at(sim, seat, hud.size, tip.pointed if tip.pointed.x >= 0.0 else hud.get_local_mouse_position())


func _set_paused(on: bool) -> void:
	user_paused = on
	hud.details = on
	if on:
		overlay.show_pause(me().hero, _alone(), mode != Mode.FRIEND)
	else:
		overlay.close()


func _on_picked(index: int) -> void:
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
			if user_paused or ended or in_lobby or sim.phase == RunSim.Phase.CHOOSING:
				return
			_protect()
			commands[0] = _my_command()
			sim.tick(commands)
			_after_tick()
		Mode.HOST:
			if host.running and not (user_paused and _alone()):
				_protect()
				host.step(_my_command())
				if not ended and not in_lobby:
					_after_tick()
		Mode.FRIEND:
			if friend.running:
				friend.step(_my_command(), _after_tick)
				hud.lost_line = friend.starved > 30 and not friend.over()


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
		hud.note_hurt(sim.hurt[seat])
		hud.announce(sim.news)
		sounds.after_tick(sim, seat, view.eye())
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
			user_paused = false
			overlay.close()
			var fresh: Array[Dictionary] = []
			if bot == null:
				Progress.remember(Past.note(sim, seat, show_names))
				fresh = Progress.finish(sim, seat)
				finds_due.append_array(Progress.found)
			_send_perks()                    # objectives may have opened something for the next run
			curtain.finish(sim, seat)
			sounds.wanted = &""
			sounds.play(&"victory" if sim.phase == RunSim.Phase.WON else &"defeat", 1.0, 0.0, 0.0)
			_show_results(sim, fresh)


## The picture of victory or defeat first, then the numbers.
func _show_results(run: RunSim, fresh: Array[Dictionary]) -> void:
	await get_tree().create_timer(1.9).timeout
	if not ended or sim != run:
		return                               # the next one has already begun
	_hide_run()
	room.show_report(run, seat, show_names, fresh)
	_update_room()
	if bot == null and not (fresh.is_empty() and finds_due.is_empty()):
		_show_unlocks(fresh)


## After the victory picture the stones that were found, then one page per thing that was opened.
func _show_unlocks(fresh: Array[Dictionary]) -> void:
	await get_tree().create_timer(0.5).timeout
	if ended:
		sounds.play(&"chest")
		curtain.show_finds(finds_due, fresh)
		finds_due = []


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
		c = bot.decide(sim, seat) if not "idle" in args else PlayerCommand.new()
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
			for i in sim.players.size():
				if not sim.players[i].offers.is_empty():
					picker.choose(sim, i)
	sim.news.clear()
	for p in sim.players:
		p.hp = p.max_hp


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


var _beacon_wait := 0.0


func _process(dt: float) -> void:
	beacon.my_name = my_name
	beacon.seeking = in_lobby and (bot == null or args.get("join", "") == "find")
	_beacon_wait -= dt
	if _beacon_wait <= 0.0:
		_beacon_wait = 0.5
		_show_beacon()
		_look_for_newer()
	if "bot" in args:
		_unattended(dt)
	if in_lobby or view == null:
		Pointer.set_fighting(false, 0.0)
		return
	var held := user_paused and _alone()
	var running := not held and sim.phase == RunSim.Phase.PLAYING
	view.frozen = held
	view.lead = friend.lead() if mode == Mode.FRIEND and friend.running else Vector2.ZERO
	view.render(Engine.get_physics_interpolation_fraction() if running and ticked else 1.0, dt)
	hud.auto_aim = auto_aim
	team.details = hud.details
	team.news = hud.news_box()
	if "point" in args:
		tip.pointed = Vector2(float(args["point"].get_slice(",", 0)), float(args["point"].get_slice(",", 1)))
	if "tab" in args:
		hud.details = true
	view.aim_mark.visible = running and view.eye() == seat
	Pointer.set_fighting(running and not hud.details and bot == null, get_window().size.y)
	if view.aim_mark.visible:
		var m := view.mouse_point()
		view.aim_mark.position = Vector3(m.x, 0.1, m.y)


var _between := 0.0


## Bots between two runs behave like people: read, go back to the lobby, shop, get ready.
func _bot_shops(dt: float) -> void:
	_between += dt
	if _between < 1.2 or not (in_lobby or (ended and room.page == RoomScreen.Page.REPORT)):
		return
	_between = 0.0
	if args.get("join", "") == "find" and mode == Mode.SOLO:
		for i in beacon.rooms.size():
			var found := beacon.rooms[i]
			if found["same"] and not found["running"] and found["name"] == args.get("whose", "Ev"):
				print("%s sees the room of %s, %d inside" % [my_name, found["name"], found["players"]])
				room.press(StringName("room%d" % i))
				return
	elif ended:
		room.press(&"main")
	elif room.page == RoomScreen.Page.SMITH:
		room.press(&"perk0")
		room.back()
	elif Progress.perks[0] < rounds + (0 if mode == Mode.HOST else 1):
		Progress.gold += 5000
		room.press(&"smith")
	elif mode == Mode.FRIEND and not friend.list.is_empty() and friend.state != Wire.Seat.READY:
		room.press(&"main")


func _unattended(dt: float) -> void:
	ran += dt
	if "rounds" in args:
		_bot_shops(dt)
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
		_on_picked(bot.like(sim, seat))
	if "quit" in args and ran > float(args["quit"]):
		if "join" in args and mode == Mode.SOLO:
			print("room is gone, back in the lobby: ", room.page == RoomScreen.Page.LOBBY)
		frame_ms.sort()
		print("frames %d  median %.2f ms  p99 %.2f ms  worst %.2f ms  enemies %d  level %d  time %.0f" % [frame_ms.size(),
				frame_ms[frame_ms.size() / 2], frame_ms[int(frame_ms.size() * 0.99)], frame_ms[-1],
				sim.horde.alive, me().level, sim.time])
		if mode != Mode.SOLO and "rounds" in args:
			print("round trips %s: might of all %s, seats %s" % [my_name, sim.players.map(func(p: PlayerState) -> float: return snappedf(p.might, 0.001)), room.seats.map(func(w: Dictionary) -> int: return w["state"])])
		if mode != Mode.SOLO:
			print("room %s: slot %d of %d, frame %d, repairs %d, delay %.0f ms, cards %d times, somebody idle %d" % [my_name, seat, sim.players.size(),
					host.frame if host else (friend.frame if friend else -1), host.repairs if host else 0, friend.delay_ms if friend else 0.0, stops, uneven])
		_quit()
