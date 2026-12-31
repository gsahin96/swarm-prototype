shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Wings of light on the back of a hero whose weapon, E and R have all evolved.
instance uniform vec3 tint : source_color = vec3(1.0, 0.9, 0.6);
instance uniform float open = 0.0;          // 0..1, they unfold
instance uniform float rush = 0.0;
varying float feather;
void vertex() {
	float side = COLOR.r * 2.0 - 1.0;
	feather = COLOR.g;
	float grown = smoothstep(COLOR.g * 0.4, COLOR.g * 0.4 + 0.6, open);
	vec3 v = VERTEX * vec3(grown, mix(0.6, 1.0, grown), 1.0);
	float beat = sin(TIME * 2.6 - UV.x * 0.9) * 0.16 + 0.1 * rush * sin(TIME * 7.0 - UV.x);
	float swing = (0.55 + beat + (1.0 - grown) * 0.9);         // folded they point backwards
	float far = abs(v.x);
	v.x = side * far * cos(swing);
	v.z -= far * sin(swing);
	v.y += beat * far * 0.35;
	VERTEX = v;
}
void fragment() {
	float across = abs(UV.y - 0.5) * 2.0;
	float quill = 1.0 - smoothstep(0.1, 0.22, across);
	float rim = smoothstep(0.7, 0.86, across);
	float run = smoothstep(0.75, 1.0, sin(UV.x * 5.0 - TIME * 4.0 + feather * 5.0));
	vec3 c = mix(tint * 0.85, vec3(1.15), smoothstep(0.0, 0.5, 0.5 - UV.x) * 0.6);
	ALBEDO = c + (quill * 0.35 + rim * 0.25 + run * 0.35) * mix(tint, vec3(1.0), 0.5);
	ALPHA = clamp(0.5 + rim * 0.35 + quill * 0.3, 0.0, 0.95) * smoothstep(1.02, 0.8, UV.x) * smoothstep(0.0, 0.25, open);
}
