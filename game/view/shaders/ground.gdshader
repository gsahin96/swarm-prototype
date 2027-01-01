shader_type spatial;
render_mode diffuse_lambert;
// Painted slabs, and what has grown or drifted over them. Alpha of both pictures is their height:
// gaps between stones fill first. `patches` says where it grows (the same picture places the grass, see Arena).
uniform sampler2D slabs : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D over : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patches : filter_linear, repeat_disable;     // r = growth, g = light and dark areas
uniform float slab_size = 9.0;
uniform float over_size = 8.0;
uniform float cover = 0.5;             // how much of the floor is grown over
uniform sampler2D shape : filter_linear, repeat_disable;       // Outline.shape: r = metres beyond the edge, g = in a hole
uniform float brim = 1.0;              // the ground reaches this far beyond the edge
uniform float cut = 0.0;               // 0 it goes on, grown over; 1 it ends there; 2 it only ends at holes
uniform float bumps = 1.0;
uniform float heat = 0.0;              // glowing cracks in `over`
uniform float heat_outside = 0.0;
uniform vec3 warm : source_color = vec3(1.0);
uniform vec3 cool : source_color = vec3(1.0);
uniform float clouds = 0.0;            // how dark the shadows of passing clouds are
varying vec2 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	vec2 near = clamp(at, vec2(-57.6), vec2(57.5));
	vec2 rim = texture(shape, ((near + 57.6) / 0.9 + 0.5) / 129.0).rg;
	float far = rim.r + distance(at, near);
	if (far > brim && (cut > 1.5 ? rim.g > 0.5 : cut > 0.5)) discard;
	vec2 a = at / slab_size;
	vec2 b = at / over_size;
	vec4 stone = texture(slabs, a);
	vec4 grown = texture(over, b);
	vec2 map = texture(patches, at / 140.0 + 0.5).rg;
	float out_ = smoothstep(brim - 1.4, brim + 1.6, far) * (cut > 0.5 && cut < 1.5 ? 0.0 : 1.0);
	float drift = smoothstep(-5.0, 1.0, far) * 0.3;
	float want = map.r + (cover - 0.5) + drift + out_ * 2.0;
	float k = smoothstep(0.42, 0.62, want + (grown.a - stone.a) * 0.16);
	vec3 c = mix(stone.rgb, grown.rgb, k);
	c *= mix(1.0, 0.72, smoothstep(0.0, 0.5, k) * smoothstep(1.0, 0.5, k));      // a soft shadow where the two meet
	c *= mix(cool, warm, map.g) * mix(0.84, 1.14, map.g);
	float cloud = texture(patches, vec2(0.5) + 0.48 * sin(at / 260.0 + vec2(TIME * 0.021, TIME * 0.013))).g;
	c *= 1.0 - clouds * smoothstep(0.5, 0.62, cloud);
	ALBEDO = c;
	float e = 0.012;
	float hx = mix(texture(slabs, a + vec2(e, 0.0)).a - stone.a, texture(over, b + vec2(e, 0.0)).a - grown.a, k);
	float hz = mix(texture(slabs, a + vec2(0.0, e)).a - stone.a, texture(over, b + vec2(0.0, e)).a - grown.a, k);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-hx * bumps, 1.0, -hz * bumps)), 0.0)).xyz);
	float fire = smoothstep(0.12, 0.6, grown.r - grown.b * 1.2) * k;
	EMISSION = grown.rgb * fire * mix(heat, heat_outside, out_) * (0.8 + 0.2 * sin(TIME * 1.3 + at.x * 0.31 + at.y * 0.17));
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
}
