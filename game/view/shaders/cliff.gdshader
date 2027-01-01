shader_type spatial;
render_mode diffuse_lambert, cull_disabled;
// The faces of the ground where it ends, and the rim of stone on top of them (see Outline.cliff). They fade into what lies below.
uniform sampler2D slabs : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 abyss : source_color = vec3(0.1, 0.1, 0.2);
uniform vec3 gleam : source_color = vec3(1.0);
uniform vec3 tone : source_color = vec3(0.6);
uniform int kind = 1;                  // Scenery: 1 sky, 2 sea, 3 lava, 4 dark
uniform float low = -10.0;             // height of what lies below
varying float high;
void vertex() {
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	vec4 stone = texture(slabs, UV / vec2(5.0, 4.0));
	vec3 c = stone.rgb * tone * 1.25;
	float top = COLOR.g;
	c *= mix(0.72 + 0.22 * sin(UV.y * 2.1 + sin(UV.x * 0.6) * 1.7), 1.25, top);
	float down = smoothstep(0.0, -low, -high);
	c = mix(c, abyss, (1.0 - top) * clamp(down * (kind == 2 || kind == 3 ? 0.35 : 0.95), 0.0, 1.0));
	ALBEDO = c;
	float line = smoothstep(0.55, 0.0, high - low);
	EMISSION = (1.0 - top) * gleam * (kind == 3 ? line * 1.2 + 0.25 * smoothstep(1.8, 0.0, high - low) : kind == 2 ? line * 0.3 : kind == 4 ? down * 0.1 : 0.0);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
