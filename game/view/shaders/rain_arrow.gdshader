shader_type spatial;
render_mode shadows_disabled;
// INSTANCE_CUSTOM.x = phase, .y = 1 while it is raining.
global uniform float horde_time;
varying float along;
void vertex() {
	along = VERTEX.z;
	float drop = fract(horde_time * 2.2 + INSTANCE_CUSTOM.x);
	VERTEX = vec3(VERTEX.x, -VERTEX.z, VERTEX.y) * INSTANCE_CUSTOM.y;
	NORMAL = vec3(NORMAL.x, -NORMAL.z, NORMAL.y);
	VERTEX.y += (1.0 - drop) * 13.0 + 0.3;
	VERTEX.x += (1.0 - drop) * 2.0;
}
void fragment() {
	vec3 wood = along > 0.42 ? vec3(0.8, 0.85, 0.9) : (along < -0.38 ? vec3(0.3, 0.9, 0.25) : vec3(0.5, 0.3, 0.14));
	ALBEDO = wood;
	EMISSION = wood * 0.6;
}
