shader_type spatial;
render_mode shadows_disabled;
// Shares the missile buffer (see missile.gdshader). A giant arrow is special, a dragon arrow evolved.
uniform float kind = 1.0;
uniform float size = 1.0;
global uniform float tick_alpha;
#include "calm.gdshaderinc"
varying float giant;
varying float along;
varying float fire;
varying float friend;
void vertex() {
	friend = step(3.5, COLOR.z);
	float state = COLOR.z - 4.0 * friend;
	fire = step(1.5, state);
	giant = state - 2.0 * fire;
	along = VERTEX.z;
	VERTEX *= abs(COLOR.w - kind) < 0.5 ? size * mix(1.0, 2.4, giant) * mix(1.0, 1.25, fire) * (1.0 - 0.2 * friend) : 0.0;
	VERTEX += transpose(mat3(MODEL_MATRIX)) * (vec3(COLOR.x, 0.0, COLOR.y) * (1.0 - tick_alpha));
}
void fragment() {
	vec3 wood = along > 0.42 ? vec3(0.8, 0.85, 0.9) : (along < -0.38 ? vec3(0.25, 0.8, 0.2) : vec3(0.5, 0.35, 0.16));
	vec3 flame = mix(vec3(1.0, 0.52, 0.02), vec3(1.0, 0.9, 0.42), clamp(along + 0.4, 0.0, 1.0));
	ALBEDO = mix(mix(wood, vec3(1.0, 0.65, 0.12), giant), flame, fire * 0.8);
	EMISSION = softer(mix(mix(wood * 0.7, vec3(1.0, 0.5, 0.06) * 1.8, giant), flame * 2.0, fire)) * (1.0 - 0.5 * friend);
}
