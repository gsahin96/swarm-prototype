shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
instance uniform float progress = 0.0;
instance uniform vec3 tint : source_color = vec3(1.0, 0.66, 0.3);
void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float a = atan(UV.y - 0.5, UV.x - 0.5);
	float rim_line = smoothstep(0.05, 0.0, abs(r - 0.95));
	float runes = smoothstep(0.03, 0.0, abs(r - 0.7)) * step(0.0, sin(a * 14.0 + progress * 5.0));
	float fill = step(r, progress) * 0.28;
	ALBEDO = tint * 1.6;
	ALPHA = clamp(rim_line + runes + fill + 0.1, 0.0, 1.0) * step(r, 1.0) * 0.9;
}
