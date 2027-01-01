shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Ice spreading over the ground in plates, each with its own shade, bright cracks between them and a torn white front.
global uniform float horde_time;
#include "calm.gdshaderinc"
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
	float plate = 0.0;
	vec2 g = at * 0.9;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 c = floor(g) + vec2(float(x), float(y));
			float d = distance(g, c + vec2(hash(c), hash(c + vec2(7.7))));
			if (d < near1) { near2 = near1; near1 = d; plate = hash(c + vec2(3.1)); } else if (d < near2) { near2 = d; }
		}
	}
	float cracks = smoothstep(0.07, 0.045, near2 - near1);
	float inner = smoothstep(0.2, 0.14, near2 - near1) * (1.0 - cracks);
	float edge = spread - 0.07 * plate;
	float front = step(edge - 0.09, r) * step(r, edge) * (1.0 - smoothstep(0.28, 0.5, age));
	float fade = 1.0 - smoothstep(seconds - 0.5, seconds, age);
	float melt = step(plate * 0.8 + 0.1, fade);                    // one plate after the other thaws
	float glint = smoothstep(0.985, 1.0, sin(horde_time * 1.7 + plate * 40.0)) * 0.5;
	vec3 c = mix(vec3(0.2, 0.5, 0.82), vec3(0.62, 0.88, 1.0), plate);
	c = mix(c, vec3(0.8, 0.96, 1.0), inner * 0.6 + glint);
	ALBEDO = softer(mix(c, vec3(0.9, 1.0, 1.06), max(cracks * 0.6, front)));
	ALPHA = clamp((0.42 + 0.14 * plate + inner * 0.12 + cracks * 0.5) * step(r, edge) * melt * step(r, 0.99 - 0.08 * plate) + front, 0.0, 0.9) * step(0.0, age) * mix(0.9, 0.7, fray.z);
}
