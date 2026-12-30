shader_type spatial;
render_mode shadows_disabled;
// Shares the bolt buffer: COLOR.w = class that shot it (1 = archer), COLOR.z = 1 for a giant arrow.
global uniform float tick_alpha;
varying float giant;
varying float along;
void vertex() {
	giant = COLOR.z;
	along = VERTEX.z;
	VERTEX *= COLOR.w > 0.5 ? mix(1.0, 2.4, giant) : 0.0;
	VERTEX += transpose(mat3(MODEL_MATRIX)) * (vec3(COLOR.x, 0.0, COLOR.y) * (1.0 - tick_alpha));
}
void fragment() {
	vec3 wood = along > 0.42 ? vec3(0.8, 0.85, 0.9) : (along < -0.38 ? vec3(0.25, 0.8, 0.2) : vec3(0.5, 0.3, 0.14));
	ALBEDO = mix(wood, vec3(1.0, 0.65, 0.12), giant);
	EMISSION = mix(wood * 0.55, vec3(1.0, 0.5, 0.06) * 1.8, giant);
}
