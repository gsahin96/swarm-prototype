shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled;
// Second pass of a hero: whatever of him is hidden well behind something else shows as a shape in his colour,
// so nobody loses himself behind a tent, a tower or a wall of brutes. His own arms do not count as "something else".
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 tint : source_color = vec3(1.0);
uniform float clear = 1.3;          // metres; a giant with a long axe needs more, see HeroMotion.room
void fragment() {
	vec4 there = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float hidden = -VERTEX.z + there.z / there.w;
	if (hidden < clear) {
		discard;
	}
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6);
	ALBEDO = tint * (0.75 + 0.5 * edge);
	ALPHA = clamp(0.34 + 0.6 * edge, 0.0, 0.9) * smoothstep(clear, clear + 0.3, hidden);
}
