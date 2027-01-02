shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// The light in the mage's crystal: it grows while he gathers a spell, and slow rays turn in it.
#include "calm.gdshaderinc"
instance uniform float charge = 0.0;
instance uniform float friend = 0.0;
instance uniform vec3 tint : source_color = vec3(0.3, 0.75, 1.0);
void vertex() {
	mat4 v = VIEW_MATRIX * MODEL_MATRIX;
	MODELVIEW_MATRIX = mat4(vec4(length(v[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(v[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), v[3]);
}
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float soft = pow(max(1.0 - r, 0.0), 2.2);
	float rays = pow(0.5 + 0.5 * sin(a * 5.0 + TIME * 1.3), 3.0) * pow(max(1.0 - r, 0.0), 1.4) * 0.6 * charge;
	float heart = smoothstep(0.3, 0.0, r) * charge;
	ALBEDO = softer(tint * (soft * 0.9 + rays) + vec3(0.9, 1.0, 1.0) * heart) * mix(1.0, 0.45, friend);
}
