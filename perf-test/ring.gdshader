shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 tint : source_color = vec3(0.3, 0.7, 1.0);
void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float a = atan(UV.y - 0.5, UV.x - 0.5);
	float rune = 0.5 + 0.5 * sin(a * 12.0 + TIME * 3.0);
	float ring = smoothstep(0.08, 0.0, abs(r - 0.92)) + smoothstep(0.05, 0.0, abs(r - 0.6)) * rune;
	ALBEDO = tint * 2.0;
	ALPHA = clamp(ring + 0.15 * step(r, 0.95), 0.0, 1.0);
}
