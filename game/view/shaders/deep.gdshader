shader_type spatial;
render_mode unshaded, shadows_disabled;
// What lies under the edge of a map: clouds, the sea, lava, or the dark with a light somewhere in it.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D over : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shape : filter_linear, repeat_disable;
uniform int kind = 1;
uniform vec3 abyss : source_color = vec3(0.1, 0.1, 0.2);
uniform vec3 gleam : source_color = vec3(1.0);
uniform vec3 light : source_color = vec3(1.0);
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float t = TIME;
	vec3 c = abyss;
	vec2 near = clamp(at, vec2(-57.6), vec2(57.5));
	float far = texture(shape, ((near + 57.6) / 0.9 + 0.5) / 129.0).r + distance(at, near);
	if (kind == 1) {
		vec2 p = at * 0.011 + vec2(t * 0.0035, t * 0.001);
		float n = texture(noise, p).r * 0.6 + texture(noise, p * 2.3 + vec2(t * 0.002, 0.3)).r * 0.4;
		float soft = smoothstep(0.34, 0.72, n);
		c = mix(abyss, mix(abyss, gleam * light, 0.85), soft);
		c *= 0.86 + 0.2 * texture(noise, p * 1.6 + vec2(0.02, 0.03)).r;
	} else if (kind == 2) {
		float n = texture(noise, at * 0.05 + vec2(t * 0.012, t * 0.007)).r - texture(noise, at * 0.05 - vec2(t * 0.009, t * 0.012) + vec2(0.37)).r;
		float web = smoothstep(0.05, 0.012, abs(n));
		float swell = texture(noise, at * 0.014 + vec2(t * 0.006, 0.0)).r;
		c = abyss * (0.72 + 0.75 * swell);
		float shore = smoothstep(5.0, 0.6, far);
		c = mix(c, c * 1.6 + vec3(0.0, 0.04, 0.04), shore);
		c += gleam * light * web * 0.11;
		float foam = smoothstep(0.5, 0.0, abs(far - 1.25 - 0.3 * sin(t * 0.9 + at.x * 0.4 + at.y * 0.3) - n * 1.4)) + smoothstep(0.7, 0.0, far - 0.75);
		c = mix(c, gleam * light * 0.75, clamp(foam, 0.0, 1.0) * 0.5);
	} else if (kind == 3) {
		vec2 p = at / 9.0 + vec2(t * 0.006, t * 0.003) + 0.06 * vec2(sin(at.y * 0.35 + t * 0.4), sin(at.x * 0.3 + t * 0.3));
		vec3 l = texture(over, p).rgb;
		float hot = smoothstep(0.1, 0.55, l.r - l.b * 1.2);
		c = l * 0.5 + l * hot * (1.9 + 0.3 * sin(t * 1.1 + at.x * 0.2 + at.y * 0.13));
		c += gleam * 0.16 * texture(noise, at * 0.02 + vec2(t * 0.01)).r;
	} else {
		float n = texture(noise, at * 0.02 + vec2(t * 0.006, -t * 0.004)).r;
		c = mix(abyss * 0.55, abyss * 1.5, n);
		float glow = smoothstep(0.58, 0.9, texture(noise, at * 0.009 + vec2(0.4, t * 0.0015)).r);
		c += gleam * glow * 0.32;
		c += gleam * 0.05 * smoothstep(9.0, 0.0, abs(far - 3.0));
	}
	ALBEDO = c;
}
