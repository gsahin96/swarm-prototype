shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Ice spreading over the ground.
global uniform float horde_time;
instance uniform float birth = -100.0;
instance uniform float seconds = 3.0;
varying vec2 at;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	float age = horde_time - birth;
	float spread = clamp(age / 0.28, 0.0, 1.0);
	float r = length(UV - vec2(0.5)) * 2.0;
	float near1 = 9.0;
	float near2 = 9.0;
	vec2 g = at * 0.9;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 c = floor(g) + vec2(float(x), float(y));
			float d = distance(g, c + vec2(hash(c), hash(c + vec2(7.7))));
			if (d < near1) { near2 = near1; near1 = d; } else if (d < near2) { near2 = d; }
		}
	}
	float cracks = smoothstep(0.09, 0.0, near2 - near1);
	float front = smoothstep(0.1, 0.0, abs(r - spread)) * (1.0 - smoothstep(0.28, 0.6, age));
	float fade = 1.0 - smoothstep(seconds - 0.5, seconds, age);
	ALBEDO = vec3(0.25, 0.65, 1.0);
	ALPHA = clamp((cracks * 0.55 + 0.16) * step(r, spread) * fade * smoothstep(1.0, 0.85, r) + front, 0.0, 1.0) * step(0.0, age);
}
