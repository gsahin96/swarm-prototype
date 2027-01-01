shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A ring of red fire running outwards; where it can be passed it is only a thin turquoise line.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
instance uniform float radius = 1.0;
instance uniform vec4 gaps = vec4(0.0);     // three angles and how far each is open to both sides
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - MODEL_MATRIX[3].xz; }
float away(float a, float b) { return abs(atan(sin(a - b), cos(a - b))); }
void fragment() {
	float r = length(at);
	float a = atan(at.y, at.x);
	float near = gaps.w > 0.0 ? min(away(a, gaps.x), min(away(a, gaps.y), away(a, gaps.z))) : 9.0;
	float shut = smoothstep(gaps.w - 0.02, gaps.w + 0.02, near);
	float n = texture(noise, vec2(a * 1.9, r * 0.12 - TIME * 0.5)).r;
	float d = r - radius;
	float core = smoothstep(0.62, 0.3, abs(d));
	float tail = smoothstep(-2.6, -0.2, d) * step(d, 0.0) * smoothstep(0.35, 0.75, n + (d + 2.6) * 0.14);
	float edge = smoothstep(0.13, 0.05, abs(d - 0.55));
	float pass = smoothstep(0.12, 0.04, abs(d)) * (1.0 - shut);
	vec3 hot = mix(vec3(1.0, 0.02, 0.05), vec3(1.7, 0.75, 0.5), smoothstep(0.3, 0.0, abs(d + 0.1)) * n);
	ALBEDO = mix(vec3(0.3, 1.3, 1.1), hot * 1.5, shut);
	ALPHA = clamp(max((core * 0.9 + tail * 0.65 + edge) * shut, pass * 0.75), 0.0, 1.0);
}
