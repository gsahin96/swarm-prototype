shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// The crescent the evolved sword throws. Mesh is a flat 2x2 plane; +Z is ahead.
global uniform float tick_alpha;
#include "calm.gdshaderinc"
uniform float kind = 6.0;
void vertex() {
	VERTEX *= abs(INSTANCE_CUSTOM.w - kind) < 0.5 ? 1.9 : 0.0;
	VERTEX += transpose(mat3(MODEL_MATRIX)) * (vec3(INSTANCE_CUSTOM.x, 0.0, INSTANCE_CUSTOM.y) * (1.0 - tick_alpha));
}
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p - vec2(0.0, -0.35));
	float edge = smoothstep(0.75, 1.02, r) * smoothstep(1.12, 1.04, r);
	float body = smoothstep(0.45, 1.0, r) * smoothstep(1.1, 1.0, r) * 0.5;
	float side = smoothstep(1.0, 0.45, abs(p.x)) * step(-0.1, p.y);
	ALBEDO = softer(mix(vec3(1.0, 0.56, 0.06), vec3(1.0, 0.9, 0.6), edge) * 1.9);
	ALPHA = clamp((edge + body) * side, 0.0, 1.0) * leave(SCREEN_UV);
}
