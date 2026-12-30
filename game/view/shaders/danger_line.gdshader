shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A strip about to be hit. UV.y runs along its length.
instance uniform float progress = 0.0;
void fragment() {
	float side = abs(UV.x - 0.5) * 2.0;
	float rim_line = smoothstep(0.86, 0.95, side) + smoothstep(0.985, 0.995, UV.y) + smoothstep(0.015, 0.005, UV.y);
	float arrows = smoothstep(0.06, 0.0, abs(fract(UV.y * 12.0 + side * 0.5) - 0.5) - 0.06) * 0.3;
	float fill = step(side, progress) * 0.3;
	ALBEDO = vec3(1.0, 0.04, 0.14) * 1.7;
	ALPHA = clamp(rim_line + arrows + fill + 0.12, 0.0, 1.0) * 0.9;
}
