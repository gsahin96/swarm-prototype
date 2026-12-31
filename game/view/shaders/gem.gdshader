shader_type spatial;
render_mode shadows_disabled;
// Cut stones. COLOR.xy = movement since the last tick, COLOR.z = value tier (0, 0.5, 1); each of the three meshes draws its own.
global uniform float tick_alpha;
global uniform float horde_time;
uniform float tier = 0.0;
varying float glint;
void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	float size2 = dot(m[0], m[0]);
	float a = horde_time * 1.7 + MODEL_MATRIX[3].x * 1.3 + MODEL_MATRIX[3].z;
	mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xz = turn * VERTEX.xz;
	NORMAL.xz = turn * NORMAL.xz;
	VERTEX.y += 0.08 * sin(horde_time * 3.0 + MODEL_MATRIX[3].z);
	VERTEX *= abs(COLOR.z - tier) < 0.2 ? 1.0 + 0.25 * tier : 0.0;
	VERTEX += (transpose(m) * (vec3(COLOR.x, 0.0, COLOR.y) * (1.0 - tick_alpha))) / size2;
	// Every stone flashes once in a while, never all together.
	glint = pow(max(sin(horde_time * 2.1 + MODEL_MATRIX[3].x * 3.7 + MODEL_MATRIX[3].z * 2.3), 0.0), 24.0);
}
void fragment() {
	// Turquoise, violet, gold: none of them is the colour of a goblin or of grass.
	vec3 deep = tier < 0.25 ? vec3(0.0, 0.2, 0.36) : (tier < 0.75 ? vec3(0.17, 0.02, 0.5) : vec3(0.62, 0.16, 0.0));
	vec3 bright = tier < 0.25 ? vec3(0.08, 0.72, 0.8) : (tier < 0.75 ? vec3(0.62, 0.3, 1.0) : vec3(1.0, 0.66, 0.12));
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Each facet catches the light in its own way.
	float facet = clamp(0.5 + 0.55 * dot(n, normalize(vec3(-0.35, 0.8, 0.5))), 0.0, 1.0);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 c = mix(deep, bright, facet * facet);
	ALBEDO = c;
	EMISSION = c * (0.55 + 0.35 * tier) + bright * edge * 0.6 + vec3(1.0) * (smoothstep(0.93, 0.99, facet) * 0.5 + glint * facet * 0.9);
	ROUGHNESS = 0.15;
	SPECULAR = 0.7;
}
