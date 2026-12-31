shader_type spatial;
// Spikes that shoot out of the ground and sink back: bones, sandstone, ice or glowing obsidian, as the king of the map likes.
// INSTANCE_CUSTOM = birth, lifetime.
global uniform float horde_time;
uniform vec3 body : source_color = vec3(0.72, 0.64, 0.5);
uniform vec3 tip : source_color = vec3(0.92, 0.88, 0.78);
uniform vec3 heat : source_color = vec3(0.25, 0.0, 0.03);       // at the foot
varying float high;
void vertex() {
	float t = (horde_time - INSTANCE_CUSTOM.x) / INSTANCE_CUSTOM.y;
	float up = (t < 0.0 || t > 1.0) ? 0.0 : smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.6, 1.0, t));
	high = clamp(VERTEX.y / 2.2 + 0.5, 0.0, 1.0);
	VERTEX *= up > 0.0 ? 1.0 : 0.0;
	VERTEX.y += (up - 1.0) * 2.4;
}
void fragment() {
	ALBEDO = mix(body, tip, smoothstep(0.25, 0.95, high));
	EMISSION = heat * (1.0 - smoothstep(0.1, 0.75, high)) * 1.6 + tip * 0.35 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ROUGHNESS = 0.6;
}
