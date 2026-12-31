shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Lightning and blade flashes on a quad, UV.y along its length.
// INSTANCE_CUSTOM = birth, seed, kind (0 lightning, 1 evolved lightning, 2 cut, 3 red cut).
global uniform float horde_time;
varying flat vec4 info;
float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float jag(float y, float s) {
	float i = floor(y);
	return mix(hash(i + s), hash(i + 1.0 + s), fract(y)) - 0.5;
}
void vertex() {
	info = INSTANCE_CUSTOM;
	float life = info.z > 1.5 ? 0.22 : 0.26;
	float age = horde_time - info.x;
	VERTEX *= (age < 0.0 || age > life) ? 0.0 : 1.0;
}
void fragment() {
	float age = (horde_time - info.x);
	vec3 c;
	float a;
	if (info.z > 1.5) {
		float t = age / 0.22;
		float taper = 1.0 - pow(abs(UV.y - 0.5) * 2.0, 2.0);
		float line = smoothstep(0.5 * taper + 0.001, 0.0, abs(UV.x - 0.5) * (1.0 + 3.0 * t));
		c = info.z > 2.5 ? vec3(1.0, 0.12, 0.2) : vec3(0.75, 0.5, 1.0);
		c = mix(c, vec3(1.0), pow(line, 6.0)) * 2.6;
		a = line * (1.0 - t) * step(UV.y, t * 5.0);
	} else {
		float s = info.y * 100.0 + floor(age * 24.0) * 7.0;
		float bend = (jag(UV.y * 9.0, s) * 0.5 + jag(UV.y * 22.0, s + 3.0) * 0.2) * smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.9, UV.y);
		float d = abs(UV.x - 0.5 - bend * 0.6);
		float core = smoothstep(0.05, 0.0, d);
		float halo = smoothstep(0.3, 0.0, d) * 0.45;
		c = mix(vec3(0.25, 0.55, 1.0), vec3(0.65, 0.35, 1.0), step(0.5, info.z));
		c = mix(c, vec3(1.0), core) * 2.6;
		a = clamp(core + halo, 0.0, 1.0) * (1.0 - age / 0.26);
	}
	ALBEDO = c;
	ALPHA = a;
}
