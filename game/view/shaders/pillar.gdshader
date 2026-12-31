shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// A column of light: evolutions, miracles, chests, beacons.
instance uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.3);
instance uniform float strength = 0.0;
void fragment() {
	float edge = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.5);
	float streaks = 0.6 + 0.4 * sin(UV.x * 60.0 + TIME * 3.0) * sin(UV.x * 23.0 - TIME * 2.0);
	ALBEDO = tint * 2.0;
	ALPHA = edge * streaks * smoothstep(0.0, 0.9, UV.y) * strength;
}
