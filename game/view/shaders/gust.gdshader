shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Snow, sand or smoke that the wind drags over the floor. INSTANCE_CUSTOM = where in its way it starts, speed, strength.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform float strength = 0.4;
varying float life;
varying float seed;
void vertex() {
	seed = INSTANCE_CUSTOM.x;
	float t = fract(TIME * INSTANCE_CUSTOM.y * 0.11 + seed);
	life = sin(t * 3.14159) * INSTANCE_CUSTOM.z;
	VERTEX.x += (t - 0.5) * 30.0;
	VERTEX.z += sin(t * 5.0 + seed * 40.0) * 1.8;
}
void fragment() {
	vec2 u = UV - 0.5;
	float soft = smoothstep(0.5, 0.12, length(vec2(u.x, u.y * 1.05)));
	float n = texture(noise, vec2(UV.x * 0.55 - TIME * 0.22 + seed, UV.y * 1.5 + seed * 7.0)).r * texture(noise, vec2(UV.x * 0.3 - TIME * 0.1, UV.y * 2.6 - seed * 3.0)).r;
	ALBEDO = tint;
	ALPHA = clamp(smoothstep(0.12, 0.6, n) * soft * life * strength, 0.0, 1.0);
}
