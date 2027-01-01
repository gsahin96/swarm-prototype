shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A strip about to be hit. UV.y runs along its length.
instance uniform float progress = 0.0;
void fragment() {
	float side = abs(UV.x - 0.5) * 2.0;
	float rim_line = smoothstep(0.86, 0.95, side) + smoothstep(0.985, 0.995, UV.y) + smoothstep(0.015, 0.005, UV.y);
	float arrows = smoothstep(0.06, 0.0, abs(fract(UV.y * 12.0 + side * 0.5) - 0.5) - 0.06) * 0.3;
	float fill = step(side, progress) * mix(0.14, 0.34, side);
	float front = smoothstep(0.14, 0.0, abs(side - progress)) * step(progress, 0.995) * 0.5;
	float last = smoothstep(0.86, 1.0, progress) * step(progress, 0.9999);
	ALBEDO = mix(vec3(1.0, 0.02, 0.05) * 1.7, vec3(1.7, 1.5, 1.4), last * 0.45);
	ALPHA = clamp(rim_line + arrows + fill + front + last * 0.25 + 0.1, 0.0, 1.0) * 0.9;
}
