class_name Pointer
extends RefCounted
## The mouse during a fight: a big white cross-hair with a black edge instead of the small arrow of the system, which nobody
## finds again among the sparks. It is drawn by the system itself, over everything and without delay.

const SHARE := 0.05                 ## of the height of the screen
const LEAST := 38
const MOST := 104

static var fighting := false
static var _size := 0


static func set_fighting(on: bool, tall: float) -> void:
	var px := clampi(roundi(tall * SHARE), LEAST, MOST) if on else 0
	if px == _size:
		return
	_size = px
	fighting = on
	if DisplayServer.get_name() == "headless":
		return
	if on:
		Input.set_custom_mouse_cursor(ImageTexture.create_from_image(picture(px)), Input.CURSOR_ARROW, Vector2(px, px) * 0.5)
	else:
		Input.set_custom_mouse_cursor(null)


## A ring, four strokes across it and a dot in the middle.
static func picture(px: int) -> Image:
	var out := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	var half := px * 0.5
	var thick := px * 0.042
	var edge := maxf(px * 0.05, 1.8)
	for y in px:
		for x in px:
			var p := Vector2(x + 0.5 - half, y + 0.5 - half)
			var r := p.length()
			var a := p.abs()
			var along := maxf(a.x, a.y)
			var far := minf(absf(r - px * 0.3) - thick, r - px * 0.05)
			far = minf(far, maxf(minf(a.x, a.y) - thick, maxf(px * 0.2 - along, along - px * 0.43)))
			var light := clampf(0.5 - far, 0.0, 1.0)
			out.set_pixel(x, y, Color(light, light, light, clampf(0.5 - far + edge, 0.0, 1.0)))
	return out
