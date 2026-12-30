shader_type spatial;
varying vec2 at;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	vec2 p = at / 3.0;
	p.x += 0.5 * mod(floor(p.y), 2.0);
	vec2 cell = floor(p);
	vec2 q = abs(fract(p) - vec2(0.5));
	float gap = smoothstep(0.47, 0.495, max(q.x, q.y));
	vec3 stone = mix(vec3(0.028, 0.034, 0.05), vec3(0.05, 0.058, 0.078), hash(cell));
	stone *= 0.85 + 0.3 * noise(at * 2.5);
	vec3 moss = vec3(0.018, 0.045, 0.024);
	float grown = smoothstep(0.55, 0.8, noise(at * 0.16) * 0.7 + noise(at * 0.9) * 0.3);
	ALBEDO = mix(mix(stone, stone * 0.45, gap), moss * (0.8 + 0.4 * noise(at * 5.0)), grown * 0.85);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
