class_name Quality
extends RefCounted
## Rich or light pictures (Progress.rich, the switch in the lobby). Light is for weak graphics cards: the same game with
## fewer pixels, one shadow map instead of two, half of the grass, and nothing that only flutters about.

const LIGHT_SCALE := 0.75


## For the whole screen; the arena asks for the rest when it is built.
static func apply(screen: Viewport) -> void:
	var rich := Progress.rich
	screen.msaa_3d = Viewport.MSAA_2X if rich else Viewport.MSAA_DISABLED
	screen.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if rich else Viewport.SCALING_3D_MODE_FSR
	screen.scaling_3d_scale = 1.0 if rich else LIGHT_SCALE
	RenderingServer.directional_shadow_atlas_set_size(2048 if rich else 1024, true)


static func arena(a: Arena) -> void:
	if Progress.rich:
		return
	a.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	a.sun.directional_shadow_max_distance = 42.0
	a.life.hide()
	a.air.amount = maxi(a.air.amount / 3, 1)
	for fire in a.fires:
		fire.hide()
	for grass in a.strewn:
		grass.visible_instance_count = grass.instance_count / 2
