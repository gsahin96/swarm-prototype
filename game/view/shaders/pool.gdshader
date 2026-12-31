shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Light playing on the oasis, or glints under the frozen pond, and rings around everyone who wades through it.
// Lies on a 2x2 plane over the water of tools/models/sites.py; `shape` follows the same bays.
global uniform float horde_time;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.8, 1.0, 1.0);
uniform float frozen = 0.0;
uniform vec4 feet[5];              // where the heroes are: x, z, 1 while they run, 1 if there is one
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float a = atan(p.x, p.y);
	float shape = mix(1.0 + 0.09 * sin(a * 3.0 + 1.0) + 0.05 * sin(a * 5.0), 1.0 + 0.07 * sin(a * 2.0 + 0.6) + 0.05 * sin(a * 5.0 + 2.0), frozen);
	float r = length(p) * 1.16 / shape;
	float inside = smoothstep(1.0, 0.93, r);
	float t = TIME * mix(0.045, 0.012, frozen);
	float n = texture(noise, at * 0.12 + vec2(t, t * 0.7)).r - texture(noise, at * 0.12 - vec2(t * 0.8, t) + vec2(0.37)).r;
	float web = smoothstep(0.045, 0.02, abs(n)) * (1.0 - 0.55 * smoothstep(0.35, 0.9, r));
	float shore = smoothstep(0.05, 0.0, abs(r - 0.9 - 0.035 * sin(TIME * 1.1 + a * 4.0))) * (1.0 - frozen);
	float rings = 0.0;
	for (int i = 0; i < 5; i++) {
		if (feet[i].w > 0.5) {
			float d = distance(at, feet[i].xy);
			float fade = smoothstep(2.4, 0.5, d);
			rings += smoothstep(0.75, 0.95, sin(d * 9.0 - TIME * mix(3.0, 9.0, feet[i].z))) * fade * mix(0.35, 0.9, feet[i].z);
		}
	}
	ALBEDO = tint;
	ALPHA = clamp(web * mix(0.4, 0.22, frozen) + shore * 0.55 + rings * (1.0 - frozen) * 0.7, 0.0, 0.85) * inside;
}
