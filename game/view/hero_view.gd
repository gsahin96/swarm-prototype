class_name HeroView
extends Node3D
## Shows one PlayerState.

const CALM_LIGHT := 0.9

var hero := 0
var calm: Color                 ## the class colour
var special: Color              ## while the passive is active
var streak: GPUParticles3D      ## trail of a leap or charge; not for the mage
var arrow: MeshInstance3D       ## archer: the arrow in his hand
var strings: Array[MeshInstance3D] = []
var help: MeshInstance3D        ## where friends must stand to lift this one up
var guard: MeshInstance3D       ## shell of the challenge, a miracle or the first moments back on one's feet

var shown: PlayerState          ## whom this shows, since the last tick
var hushed := false             ## a friend whose effects I do not want to see: the hero stays, his glow goes
var bear: BearView              ## the druid's other shape
var unarmed := false            ## the paladin's shield is flying about
var _shield := 1.0
var _before := Vector3.ZERO

var rig := Node3D.new()
var skeleton: Skeleton3D
var motion: HeroMotion
var body := MeshInstance3D.new()
var material: ShaderMaterial
var cape := CapeMotion.new()
var hurt_glow := 0.0
var light := OmniLight3D.new()
var glory: Glory                    ## ring under the feet, wings


func _init(hero_id: int) -> void:
	hero = hero_id
	calm = HeroInfo.glow(hero)
	special = HeroInfo.glow(hero, true)


func _ready() -> void:
	add_child(rig)
	motion = HeroMotion.of(hero)
	rig.scale = Vector3.ONE * motion.size
	var sk := CharacterRig.hero_skeleton(motion.joints)
	skeleton = sk
	rig.add_child(sk)
	# Heroes carry a stronger edge of light in their own colour, so they stand out from any crowd.
	material = Models.painted(0.16)
	material.set_shader_parameter("rim", 0.75)
	material.set_shader_parameter("rim_tint", calm.lerp(Color.WHITE, 0.35))
	var shape := Models.shader("behind")
	shape.set_shader_parameter("clear", motion.room)
	shape.set_shader_parameter("tint", calm.lerp(Color.WHITE, 0.15))
	material.next_pass = shape
	body.mesh = CharacterRig.hero_mesh(hero)
	body.material_override = material
	sk.add_child(body)
	body.skin = sk.create_skin_from_rest_transforms()
	body.skeleton = NodePath("..")
	light.light_color = calm
	light.light_energy = CALM_LIGHT
	light.omni_range = 7.0
	light.position = Vector3(0.4, 2.2, 0.3)
	rig.add_child(light)
	if hero in [Hero.ARCHER, Hero.WARRIOR, Hero.ROGUE, Hero.BARBARIAN, Hero.MONK, Hero.EXILE]:
		_build_streak()
	if hero == Hero.ARCHER:
		_build_arrow()
	if hero == Hero.DRUID:
		bear = BearView.new()
		rig.add_child(bear)
	_build_guard()
	# A ring under the feet, so players never lose themselves in a crowd.
	glory = Glory.new(rig)
	add_child(glory)


## Metres to the top of his head, where the bar stands over him.
func tall() -> float:
	return 3.0 * motion.size / HeroMotion.RIG_SCALE


func after_tick(p: PlayerState, hurt: float) -> void:
	shown = p
	if hurt > 0.0:
		hurt_glow = 1.0
		motion.flinch = maxf(motion.flinch, clampf(hurt / p.max_hp * 9.0, 0.0, 1.0))
	motion.after_tick(p)


## `ready` = there is something to attack. `dt` is 0 while the run is paused.
func render(p: PlayerState, alpha: float, ready: bool, dt: float) -> void:
	var at := p.prev_pos.lerp(p.pos, alpha)
	position = Vector3(at.x, 0, at.y)
	var whirls := hero == Hero.BARBARIAN and p.wrath_left > 0.0
	if whirls:                              # once round for every blow
		rig.rotation.y += dt * TAU / BarbarianHero.period(p)
	else:
		rig.rotation.y = lerp_angle(rig.rotation.y, motion.looks(p), 1.0 - exp(-motion.turning(p) * dt))
	if p.dance_left > 0.0:
		rig.rotation.y += dt * 24.0
	hurt_glow = move_toward(hurt_glow, 0.0, dt * 5.0)
	var on := Hero.of(p.hero).passive_on(p)
	var tone := special if on else calm
	light.light_color = light.light_color.lerp(tone, 1.0 - exp(-12.0 * dt))
	light.light_energy = lerpf(light.light_energy, 2.2 if on else CALM_LIGHT, 1.0 - exp(-12.0 * dt))
	motion.update(p, rig.rotation.y, ready, dt)
	cape.update(position, rig.rotation.y, dt)
	CharacterRig.apply_pose(skeleton, motion.pose, motion.hip, cape.cape, cape.hem, motion.joints[0])
	if hero == Hero.BARBARIAN:
		skeleton.set_bone_pose_scale(HeroMotion.R_HAND, Vector3.ONE * (motion as BarbarianMotion).axe)
	glory.render(p, light.light_color, calm.lerp(Color.WHITE, 0.25), motion.bone_place(HeroMotion.CHEST) + motion.pose[HeroMotion.CHEST] * Vector3(0, 0.1, -0.2), motion.pose[HeroMotion.CHEST], bear == null or bear.born < 0.5, dt)
	if hero == Hero.PALADIN:
		_carry_shield(dt)
	material.set_shader_parameter("stain", Color(0.9, 0.06, 0.05) * hurt_glow)
	if streak:
		streak.emitting = (p.dash_left > 0.0 and hero != Hero.BARBARIAN or p.dance_left > 0.0 or p.wrath_left > 0.0) and not hushed
	if hero == Hero.BARBARIAN:
		# Up and down again within the leap.
		var way := 1.0 - p.dash_left / BarbarianHero.LEAP_SECONDS
		# Heavy as he is: quickly up, a moment that hangs, and down like a stone.
		var late := way * way * (1.6 - 0.6 * way)
		rig.position.y = 4.0 * late * (1.0 - late) * 3.0 if p.dash_left > 0.0 else move_toward(rig.position.y, 0.0, dt * 30.0)
	if hero == Hero.BLOODLORD:              # into the ground, and out of it again
		rig.position.y = lerpf(rig.position.y, -2.6 if p.pool_left > 0.22 else 0.0, 1.0 - exp(-(11.0 if p.pool_left > 0.22 else 16.0) * dt))
	if bear:
		bear.render(p, motion.shot, motion.shots, position.distance_to(_before), dt)
		skeleton.visible = bear.born < 0.5
	_before = position
	if hero == Hero.ARCHER:
		rig.position.y = lerpf(rig.position.y, 0.45 if p.dash_left > 0.0 else 0.0, 1.0 - exp(-18.0 * dt))
		_place_arrow(p, motion as ArcherMotion)
	if guard:
		var left := clampf(maxf(maxf(p.guard_left, p.wrath_left), p.safe_left) / 0.6, 0.0, 1.0)
		guard.set_instance_shader_parameter("tint", Color(0.5, 0.3, 1.0) if p.dance_left > 0.0 else Color(1.0, 0.86, 0.1) if p.wrath_left > 0.0 else (Color(1.0, 0.74, 0.25) if p.guard_left > p.safe_left else Color(1.0, 0.9, 0.55)))
		guard.visible = left > 0.0 and not hushed and p.pool_left <= 0.0
		guard.set_instance_shader_parameter("strength", left)


## The shield sits on a spare bone that follows the left arm; without it the bone shrinks to nothing.
func _carry_shield(dt: float) -> void:
	_shield = move_toward(_shield, 0.001 if unarmed else 1.0, dt * (30.0 if unarmed else 9.0))
	var arm := skeleton.get_bone_global_rest(7)
	var grip := arm.origin + Vector3(0.12, -0.17, 0.03)
	var size := Transform3D(Basis.from_scale(Vector3.ONE * _shield), grip - grip * _shield)
	skeleton.set_bone_global_pose(CharacterRig.WING_L, skeleton.get_bone_global_pose(7) * arm.affine_inverse() * size * skeleton.get_bone_global_rest(CharacterRig.WING_L))


## The circle around a fallen player; it fills while a friend stands in it.
func show_help(p: PlayerState, party: bool) -> void:
	rig.visible = not p.gone
	var on := party and not p.alive and not p.gone
	if on and help == null:
		help = MeshInstance3D.new()
		var flat := PlaneMesh.new()
		flat.size = Vector2(2, 2)
		help.mesh = flat
		var mat := ShaderMaterial.new()
		mat.shader = load("res://view/shaders/warning.gdshader")
		help.material_override = mat
		help.scale = Vector3(Party.REVIVE_RADIUS, 1, Party.REVIVE_RADIUS)
		help.position.y = 0.08
		add_child(help)
		help.set_instance_shader_parameter("tint", Color(0.35, 0.85, 0.5))
	if help:
		help.visible = on
		if on:
			help.set_instance_shader_parameter("progress", p.revive)


func _build_arrow() -> void:
	arrow = MeshInstance3D.new()
	arrow.mesh = CharacterRig.arrow_mesh()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://view/shaders/held_arrow.gdshader")
	arrow.material_override = mat
	rig.add_child(arrow)
	var thread := BoxMesh.new()
	thread.size = Vector3(0.014, 0.014, 1.0)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.95, 0.95, 0.88)
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	thread.material = white
	for i in 2:
		var s := MeshInstance3D.new()
		s.mesh = thread
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rig.add_child(s)
		strings.append(s)


## Keeps the string between the bow tips and the fingers, and the arrow in the hand or on the string.
func _place_arrow(p: PlayerState, m: ArcherMotion) -> void:
	var bow := m.bone_frame(13)
	var hand := m.bone_place(12)
	var rest := bow * Vector3(0, 0.29, 0)
	var nock := rest.lerp(hand, m.string_pull)
	for i in 2:
		var tip := bow * Vector3(0, 0.29, CharacterRig.BOW_HALF * (1.0 if i == 0 else -1.0))
		var span := nock - tip
		strings[i].transform = Transform3D(Basis.looking_at(span, Vector3.RIGHT) * Basis.from_scale(Vector3(1, 1, span.length())), (tip + nock) * 0.5)
	arrow.visible = m.holding and p.alive
	if arrow.visible:
		# Out of the quiver it still points down his back; on the bow it lies over the grip.
		var down := m.pose[2] * Vector3(0.33, -0.94, 0.0)
		var ahead := (bow.origin - hand).normalized()
		var dir := down.slerp(ahead, m.nocked).normalized()
		var giant := Hero.of(p.hero).passive_on(p)
		var size := 1.5 if giant else 1.0
		arrow.transform = Transform3D(Basis.looking_at(-dir, Vector3.RIGHT) * Basis.from_scale(Vector3(size, size, 1.0)), hand + dir * 0.5)
		(arrow.material_override as ShaderMaterial).set_shader_parameter("giant", 1.0 if giant else 0.0)


func _build_guard() -> void:
	guard = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.35
	ball.height = 2.7
	guard.mesh = ball
	var mat := ShaderMaterial.new()
	mat.shader = load("res://view/shaders/guard.gdshader")
	guard.material_override = mat
	guard.position.y = 1.0
	guard.scale = Vector3.ONE * motion.size / HeroMotion.RIG_SCALE
	guard.visible = false
	guard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(guard)


## Wisps in the class colour, left behind by a leap or charge.
func _build_streak() -> void:
	streak = GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.45
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_max = 0.6
	pm.scale_min = 0.4
	pm.color = Color(calm, 0.7)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.45, 0.45)
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	var qm := StandardMaterial3D.new()
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.vertex_color_use_as_albedo = true
	qm.albedo_texture = soft
	quad.material = qm
	streak.process_material = pm
	streak.draw_pass_1 = quad
	streak.amount = 90
	streak.lifetime = 0.4
	streak.emitting = false
	streak.position.y = 1.0
	streak.visibility_aabb = AABB(Vector3(-9, -2, -9), Vector3(18, 5, 18))
	add_child(streak)
