shader_type spatial;
uniform float giant = 0.0;
varying float along;
void vertex() {
	along = VERTEX.z;
}
void fragment() {
	vec3 wood = along > 0.42 ? vec3(0.8, 0.85, 0.9) : (along < -0.38 ? vec3(0.25, 0.8, 0.2) : vec3(0.5, 0.35, 0.16));
	ALBEDO = mix(wood, vec3(1.0, 0.65, 0.12), giant);
	EMISSION = mix(wood * 0.2, vec3(1.0, 0.5, 0.06) * 1.6, giant);
}
