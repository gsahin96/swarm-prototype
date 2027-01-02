shader_type spatial;
render_mode unshaded, skip_vertex_transform, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// The thin rings of the stones on the ground. They keep their width while they grow.
// Instance matrix: column 0 = radius at birth, radius at the end, life, column 1 = birth, shape, whose feet it stays at (-1 nobody's),
// column 2.x = width in metres. COLOR = its tone; alpha: a friend's are paler.
#include "calm.gdshaderinc"
global uniform float horde_time;
uniform vec3 homes[5];
varying flat int shape;              // StoneView: 0 a line, 1 frost, 2 a line with small stars on it, 3 closing in
varying flat float t;
varying flat float metres;
varying flat float wide;
varying vec2 at;
float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }
void vertex() {
	vec3 size = MODEL_MATRIX[0].xyz;
	vec3 info = MODEL_MATRIX[1].xyz;
	vec3 here = MODEL_MATRIX[3].xyz;
	t = (horde_time - info.x) / max(size.z, 0.01);
	shape = int(info.y + 0.5);
	wide = MODEL_MATRIX[2].x;
	float k = clamp(t, 0.0, 1.0);
	metres = mix(size.x, size.y, shape == 3 ? k * k : 1.0 - pow(1.0 - k, 3.0));
	if (info.z > -0.5) {
		here.xz = homes[int(info.z + 0.5)].xz;
	}
	at = VERTEX.xz * (metres + 0.7) * ((t < 0.0 || t > 1.0) ? 0.0 : 1.0);
	VERTEX = (VIEW_MATRIX * vec4(here + vec3(at.x, 0.0, at.y), 1.0)).xyz;
	NORMAL = mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0);
}
void fragment() {
	float r = length(at);
	float a = atan(at.y, at.x) / 6.28318 + 0.5;
	float d = r - metres;
	float soft = fwidth(r);
	float line = 1.0 - smoothstep(wide * 0.5, wide * 0.5 + soft + 0.02, abs(d));
	float light = line;
	float body = line * 0.9 + smoothstep(-wide * 9.0, 0.0, d) * step(d, 0.0) * 0.22;
	if (shape == 3) {
		light = 0.0;                     // dark silver, it has no light of its own
	} else if (shape == 1) {
		// Crystals of every length standing on the line, most of them outwards.
		float n = max(floor(metres * 9.0), 12.0);
		float cell = floor(a * n);
		float across = abs(fract(a * n) - 0.5) * 2.0;
		float high = (0.16 + 0.44 * hash(cell)) * (hash(cell + 7.0) > 0.3 ? 1.0 : -0.6);
		float along = d / high;
		float needle = step(0.0, along) * (1.0 - smoothstep(0.0, 0.14, across - (1.0 - along) * 0.75));
		light = max(line * 0.6, needle * step(0.5, fract(a * n)));
		body = max(body, needle * 0.85);
	} else if (shape == 2) {
		float n = max(floor(metres * 3.2), 6.0);
		vec2 q = vec2((fract((a + t * 0.02) * n) - 0.5) / n * 6.28318 * metres, d) / 0.2;
		float star = smoothstep(0.0, 0.16, 1.0 - sqrt(abs(q.x)) - sqrt(abs(q.y)));
		light = max(light * 0.4, star);
		body = max(body, star);
	}
	ALBEDO = softer(mix(COLOR.rgb * 1.3, vec3(1.5), light * 0.45));
	ALPHA = clamp(body, 0.0, 1.0) * smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.5, 1.0, t)) * COLOR.a * mix(1.0, 0.7, fray.z) * mix(leave(SCREEN_UV), 1.0, 0.5);
}
