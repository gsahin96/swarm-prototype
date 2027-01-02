shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
// A stone that has just fallen: its picture turned to the camera, a light running over it now and then, and a halo with slow rays.
// Over everything, for it is never longer there than two seconds. The picture takes the middle of the quad.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
instance uniform vec3 tint : source_color = vec3(1.0);
instance uniform float halo = 1.0;
instance uniform float turn = 0.0;          // radians
instance uniform float strength = 1.0;
const float PART = 0.44;
void vertex() {
	float wide = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * wide, INV_VIEW_MATRIX[1] * wide, INV_VIEW_MATRIX[2] * wide, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p / PART;
	vec4 gem = texture(picture, q * 0.5 + vec2(0.5)) * step(max(abs(q.x), abs(q.y)), 1.0);
	float run = smoothstep(0.22, 0.0, abs(q.x + q.y * 0.45 - (fract(TIME * 0.62) * 5.0 - 2.0))) * gem.a;
	float glow = pow(max(1.0 - r, 0.0), 2.2);
	float ray = pow(max(cos(a * 4.0 + TIME * 0.7), 0.0), 14.0) + 0.6 * pow(max(cos(a * 3.0 - TIME * 0.5), 0.0), 18.0);
	float light = clamp(glow * 1.25 + ray * smoothstep(1.0, 0.25, r) * 0.45, 0.0, 1.0) * halo;
	float dusk = smoothstep(1.14, 0.96, length(q)) * (1.0 - gem.a);      // a little shade around it, or the pale ones drown in their light
	ALBEDO = mix(mix(tint * 1.2, vec3(1.3), glow * 0.25), gem.rgb * 1.05 + vec3(run * 0.5), gem.a) * (1.0 - 0.45 * dusk);
	ALPHA = max(light * 0.66, gem.a) * strength;
}
