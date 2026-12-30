shader_type spatial;
// Bone spikes that shoot out of the ground and sink back. INSTANCE_CUSTOM = birth, lifetime.
global uniform float horde_time;
void vertex() {
	float t = (horde_time - INSTANCE_CUSTOM.x) / INSTANCE_CUSTOM.y;
	float up = (t < 0.0 || t > 1.0) ? 0.0 : smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.6, 1.0, t));
	VERTEX *= up > 0.0 ? 1.0 : 0.0;
	VERTEX.y += (up - 1.0) * 2.4;
}
void fragment() {
	ALBEDO = vec3(0.72, 0.64, 0.5);
	EMISSION = vec3(0.25, 0.0, 0.03);
	ROUGHNESS = 0.7;
}
