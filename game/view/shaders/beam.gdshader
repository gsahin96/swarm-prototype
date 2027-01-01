shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A beam over the ground from the king outwards. Until it burns only its edges show, filling up.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
instance uniform float progress = 0.0;      // of the warning
instance uniform float lit = 0.0;
varying vec2 at;
varying float along;
void vertex() {
	at = VERTEX.xz;
	along = (VERTEX.z * 0.5 + 0.5) * length(MODEL_MATRIX[2].xyz) * 2.0;
}
void fragment() {
	float side = abs(at.x);
	float n = texture(noise, vec2(along * 0.09 - TIME * 1.1, at.x * 0.3)).r;
	float rim_line = smoothstep(0.84, 0.95, side);
	float dash = step(0.35, fract(along * 0.5 - TIME * 1.5));
	float warn = rim_line * mix(0.45, 1.0, dash) + step(side, progress) * 0.2 + 0.1;
	float body = smoothstep(1.0, 0.72, side) * mix(0.72, 1.0, n);
	float core = smoothstep(0.42, 0.1, side + (n - 0.5) * 0.35);
	ALBEDO = mix(vec3(1.0, 0.02, 0.05) * 1.6, mix(vec3(1.5, 0.05, 0.06), vec3(1.9, 1.45, 1.2), core), lit);
	ALPHA = clamp(mix(warn, body, lit), 0.0, 1.0) * 0.95;
}
