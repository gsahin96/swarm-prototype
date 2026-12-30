class_name Hud
extends Control
## Always-on readouts, drawn in one go.

const GOLD := Color(0.96, 0.8, 0.42)
const TEXT := Color(0.93, 0.94, 0.97)
const DIM := Color(0.66, 0.7, 0.78)
const PANEL := Color(0.04, 0.05, 0.09, 0.78)
const HINT := "WASD hareket   ·   Fare nişan   ·   %s (6. seviye)   ·   C otomatik nişan   ·   Tekerlek yakınlaştır   ·   Esc duraklat"
const HINT_SECONDS := 14.0
const TOAST_SECONDS := 3.5
const NEWS := {
	&"friend_down": "Bir arkadaşın düştü, yanına git!",
	&"back_up": "Yeniden ayakta!",
	&"boss_coming": "Sürü dağılıyor...",
	&"boss_here": "KEMİK KRAL GELDİ",
	&"boss_furious": "Kemik Kral öfkelendi!",
	&"boss_enraged": "Kemik Kral çıldırdı, acele et!",
	&"boss_dead": "KEMİK KRAL DEVRİLDİ"}

var sim: RunSim
var slot := 0
var auto_aim := false
var shown_hp := 100.0
var hurt := 0.0
var shown_boss := 1.0
var toast := ""
var toast_left := 0.0
var lost_line := false          ## nothing has come from the host for a while
var vignette := ColorRect.new()
var vignette_mat := ShaderMaterial.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette_mat.shader = load("res://view/shaders/vignette.gdshader")
	vignette.material = vignette_mat
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.show_behind_parent = true
	add_child(vignette)


func note_hurt(amount: float) -> void:
	if amount > 0.0:
		hurt = minf(hurt + 0.35, 1.0)


func _process(dt: float) -> void:
	if sim == null:
		return
	var p := sim.players[slot]
	shown_hp = lerpf(shown_hp, p.hp, 1.0 - exp(-10.0 * dt))
	hurt = move_toward(hurt, 0.0, dt * 1.6)
	toast_left = maxf(toast_left - dt, 0.0)
	var low := 0.35 if p.alive and p.hp < p.max_hp * 0.3 else 0.0
	vignette_mat.set_shader_parameter("strength", maxf(hurt * 0.7, low))
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	var p := sim.players[slot]
	var who := HeroInfo.LIST[p.hero]
	var w := size.x
	var h := size.y
	# Experience across the top.
	draw_rect(Rect2(0, 0, w, 16), PANEL)
	draw_rect(Rect2(0, 0, w * clampf(float(p.xp) / p.xp_needed(), 0.0, 1.0), 16), Color(0.25, 0.8, 0.5))
	_text(Vector2(24, 56), "Seviye %d" % p.level, 30, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_text(Vector2(w * 0.5, 66), clock(sim.time), 44, TEXT)
	_text(Vector2(w * 0.5, 92), _goal(), 18, DIM)
	_boss_bar(w)
	if lost_line:
		_text(Vector2(w * 0.5, 210), "Bağlantı bekleniyor...", 30, Color(1.0, 0.6, 0.4))
	if toast_left > 0.0:
		_text(Vector2(w * 0.5, 250), toast, 46, Color(GOLD, clampf(toast_left * 2.0, 0.0, 1.0)))
	_text(Vector2(w - 24, 56), "%d öldürme" % p.kills, 30, TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(Vector2(w - 24, 84), "%d düşman  ·  %d FPS" % [sim.horde.alive, Engine.get_frames_per_second()], 18, DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	# Health.
	var bar := Rect2(w * 0.5 - 220, h - 62, 440, 30)
	draw_rect(bar.grow(4), PANEL)
	var full := clampf(p.hp / p.max_hp, 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(shown_hp / p.max_hp, 0.0, 1.0), 30)), Color(0.95, 0.85, 0.75))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * full, 30)), Color(0.8, 0.2, 0.2) if full < 0.3 else Color(0.3, 0.68, 0.32))
	_text(Vector2(w * 0.5, h - 40), "%d / %d" % [ceili(p.hp), int(p.max_hp)], 20, TEXT)
	_passive(Vector2(w * 0.5 - 422, h - 74), p)
	_ability(Vector2(w * 0.5 - 360, h - 82), "E", p.skill_wait, p.skill_cooldown, "", [_meteor_icon, _leap_icon, _charge_icon][p.hero])
	_ability(Vector2(w * 0.5 - 290, h - 82), "R", p.ult_wait, p.ult_cooldown,
			"Sv %d" % PlayerState.ULT_LEVEL if p.level < PlayerState.ULT_LEVEL else "",
			[_ice_icon, _rain_icon, _roar_icon][p.hero])
	_aim_chip(Vector2(w * 0.5 + 244, h - 66))
	if sim.time < HINT_SECONDS:
		var hint: String = HINT % who["keys"]
		var a := clampf(HINT_SECONDS - sim.time, 0.0, 1.0)
		var size_x := _font().get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 48
		draw_rect(Rect2(w * 0.5 - size_x * 0.5, h - 216, size_x, 80), Color(PANEL, PANEL.a * a))
		_text(Vector2(w * 0.5, h - 186), hint, 22, Color(TEXT, a))
		_text(Vector2(w * 0.5, h - 152), "Pasif, " + str(who["passive"]), 22, Color(who["special"], a))


## One ability slot. `locked` replaces the cooldown with the reason it cannot be used yet.
func _ability(at: Vector2, key: String, wait: float, cooldown: float, locked: String, icon: Callable) -> void:
	var box := Rect2(at, Vector2(56, 56))
	var ready := wait <= 0.0 and locked == ""
	draw_rect(box.grow(4), GOLD if ready else PANEL)
	icon.call(box)
	if locked != "":
		draw_rect(box, Color(0, 0, 0, 0.78))
		_text(box.get_center() + Vector2(0, 7), locked, 19, DIM)
	elif not ready:
		draw_rect(Rect2(box.position, Vector2(56, 56 * wait / cooldown)), Color(0, 0, 0, 0.72))
		_text(box.get_center() + Vector2(0, 9), str(ceili(wait)), 26, TEXT)
	_text(Vector2(box.get_center().x, box.position.y - 12), key, 20, GOLD if ready else DIM)


## Smaller than the ability slots, because there is no key to press. The fill is time left or progress.
func _passive(at: Vector2, p: PlayerState) -> void:
	var box := Rect2(at, Vector2(44, 44))
	var on := Hero.of(p.hero).passive_on(p)
	var tone: Color = HeroInfo.LIST[p.hero]["special"]
	draw_rect(box.grow(4), tone if on else PANEL)
	draw_rect(box, tone.darkened(0.85))
	var filled := 44.0 * Hero.of(p.hero).passive_share(p)
	draw_rect(Rect2(box.position.x, box.end.y - filled, 44, filled), tone.darkened(0.3 if on else 0.6))
	for n in 3:
		var from := box.position + Vector2(9 + n * 9, 31 - n * 3)
		draw_line(from, from + Vector2(9, -14), Color.WHITE if on else tone, 3.5)
	_text(Vector2(box.get_center().x, box.position.y - 12), "Pasif", 16, tone if on else DIM)


func _meteor_icon(box: Rect2) -> void:
	draw_rect(box, Color(0.16, 0.07, 0.05))
	draw_circle(box.get_center() + Vector2(5, 5), 13, Color(1.0, 0.45, 0.12))
	draw_line(box.position + Vector2(8, 8), box.get_center(), Color(1.0, 0.75, 0.3), 5.0)


func _leap_icon(box: Rect2) -> void:
	draw_rect(box, Color(0.05, 0.13, 0.06))
	var from := box.position + Vector2(12, 46)
	for n in 3:
		_arrow(from, from + Vector2.from_angle(-1.25 + n * 0.45) * 36, Color(0.6, 1.0, 0.5))


func _rain_icon(box: Rect2) -> void:
	draw_rect(box, Color(0.05, 0.13, 0.06))
	for n in 3:
		var top := box.position + Vector2(15 + n * 14, 8 + (n % 2) * 8)
		_arrow(top, top + Vector2(-4, 32), Color(0.7, 1.0, 0.5))


func _charge_icon(box: Rect2) -> void:
	draw_rect(box, Color(0.17, 0.08, 0.03))
	var c := box.get_center() + Vector2(6, 0)
	draw_circle(c, 17, Color(1.0, 0.78, 0.35))
	draw_circle(c, 14, Color(0.85, 0.38, 0.12))
	draw_circle(c, 5, Color(0.85, 0.88, 0.95))
	for n in 3:
		draw_line(box.position + Vector2(5, 16 + n * 12), box.position + Vector2(15, 16 + n * 12), Color(1.0, 0.8, 0.5), 3.0)


func _roar_icon(box: Rect2) -> void:
	draw_rect(box, Color(0.17, 0.05, 0.03))
	var c := box.get_center()
	draw_circle(c, 6, Color(1.0, 0.8, 0.4))
	for n in 4:
		var way := Vector2.from_angle(n * TAU / 4.0 + PI / 4.0)
		_arrow(c + way * 25, c + way * 11, Color(1.0, 0.55, 0.25))


func _arrow(from: Vector2, to: Vector2, tint: Color) -> void:
	var back := (from - to).normalized() * 9.0
	draw_line(from, to, tint, 3.0)
	draw_line(to, to + back.rotated(0.55), tint, 3.0)
	draw_line(to, to + back.rotated(-0.55), tint, 3.0)


func _ice_icon(box: Rect2) -> void:
	draw_rect(box, Color(0.04, 0.1, 0.2))
	for n in 6:
		var arm := Vector2.from_angle(n * TAU / 6.0 + PI / 6.0)
		var c := box.get_center()
		draw_line(c, c + arm * 21, Color(0.55, 0.88, 1.0), 3.0)
		for side: float in [-0.8, 0.8]:
			draw_line(c + arm * 12, c + arm * 12 + arm.rotated(side) * 8, Color(0.55, 0.88, 1.0), 2.5)


## The boss's health across the top, with a notch where his second phase starts.
func _boss_bar(w: float) -> void:
	if sim.boss == null or sim.victory_at < INF:
		return
	var share := clampf(sim.horde.hp[Boss.INDEX] / sim.boss.max_hp, 0.0, 1.0)
	shown_boss = lerpf(shown_boss, share, 0.12)
	var bar := Rect2(w * 0.5 - 460, 142, 920, 24)
	draw_rect(bar.grow(4), PANEL)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * shown_boss, 24)), Color(0.98, 0.8, 0.7))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, 24)), Color(0.72, 0.08, 0.16))
	draw_rect(Rect2(bar.position.x + bar.size.x * Boss.FURY_BELOW - 1.5, bar.position.y, 3, 24), GOLD)
	_text(Vector2(w * 0.5, 134), "Kemik Kral", 26, GOLD)


func _goal() -> String:
	if sim.victory_at < INF:
		return "Kemik Kral devrildi"
	if sim.boss:
		var left := Boss.ENRAGE_AFTER - (sim.time - sim.boss.born)
		return "Çıldırmasına %s" % clock(left) if left > 0.0 else "Çıldırdı, her vuruşu ağırlaşıyor"
	if sim.time >= Waves.RUN_SECONDS:
		return "Kemik Kral geliyor"
	return "%s'da Kemik Kral geliyor" % clock(Waves.RUN_SECONDS)


## Big short messages in the upper half of the screen.
func announce(news: Array[StringName]) -> void:
	for n in news:
		if n == &"friend_down" and not sim.players[slot].alive:
			continue                     # the team display already says so, bigger
		if n in NEWS or n == &"ult_unlocked":
			toast = NEWS.get(n, HeroInfo.LIST[sim.players[slot].hero]["unlocked"])
			toast_left = TOAST_SECONDS


func say(words: String) -> void:
	toast = words
	toast_left = TOAST_SECONDS


func _aim_chip(at: Vector2) -> void:
	var label := "C  %s nişanı: %s" % [HeroInfo.LIST[sim.players[slot].hero]["shot"], "otomatik" if auto_aim else "fare"]
	var wide := _font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 28
	draw_rect(Rect2(at, Vector2(wide, 38)), PANEL)
	_text(at + Vector2(14, 26), label, 20, TEXT, HORIZONTAL_ALIGNMENT_LEFT)


func _font() -> Font:
	return get_theme_default_font()


func _text(at: Vector2, words: String, px: int, tint: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var wide := _font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= wide * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= wide
	draw_string_outline(_font(), at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Color(0, 0, 0, 0.7 * tint.a))
	draw_string(_font(), at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)


static func clock(seconds: float) -> String:
	var s := int(seconds)
	return "%02d:%02d" % [s / 60, s % 60]
