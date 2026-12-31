shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// A burning edge on a flat 2x2 plane: the death wave, the chained ring. `wide` is in shares of the radius.
instance uniform vec3 tint : source_color = vec3(1.0, 0.1, 0.25);
instance uniform float wide = 0.05;
instance uniform float fill = 0.0;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float teeth = 0.5 + 0.5 * sin(a * 40.0 + TIME * 6.0);
	float edge = smoothstep(wide, 0.0, abs(r - 1.0 + wide)) + smoothstep(wide * 3.0, 0.0, abs(r - 1.0 + wide)) * 0.35 * teeth;
	ALBEDO = tint * 2.4;
	ALPHA = clamp(edge + fill * smoothstep(0.3, 1.0, r) * 0.5, 0.0, 1.0) * step(r, 1.0);
}
