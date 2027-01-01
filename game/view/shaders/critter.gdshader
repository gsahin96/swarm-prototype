shader_type spatial;
render_mode diffuse_lambert_wrap, cull_disabled;
// Small things that live on a map. The graphics card moves them all: nothing here ever touches the rules.
// UV.x = how far out on a wing a corner is (left is negative). INSTANCE_CUSTOM = where in its round it starts, speed, size, shade.
uniform int mode = 0;            // 0 butterfly, 1 bird, 2 tumbleweed, 3 bubble of lava, 4 puff of steam
uniform float glow = 0.0;
uniform vec3 one : source_color = vec3(1.0);
uniform vec3 other : source_color = vec3(1.0);
varying vec3 tint;
vec3 flutter(float t, float p) {
	return vec3(sin(t * 0.55 + p * 6.0) * 3.2 + sin(t * 1.7 + p) * 0.6, 0.75 + 0.35 * sin(t * 1.3 + p * 9.0) + 0.12 * sin(t * 6.0), cos(t * 0.43 + p * 11.0) * 2.8 + cos(t * 1.9) * 0.5);
}
vec3 ring(float t, float p, float wide) {
	return vec3(sin(t + p * 6.283) * wide, sin(t * 2.3 + p * 20.0) * 0.6, cos(t + p * 6.283) * wide * 0.8);
}
void vertex() {
	float p = INSTANCE_CUSTOM.x;
	float t = TIME * INSTANCE_CUSTOM.y + p * 50.0;
	float size = INSTANCE_CUSTOM.z;
	tint = mix(one, other, INSTANCE_CUSTOM.w);
	if (mode <= 1) {
		vec3 here = mode == 0 ? flutter(t, p) : ring(t * 0.22, p, 13.0);
		vec3 there = mode == 0 ? flutter(t + 0.06, p) : ring(t * 0.22 + 0.02, p, 13.0);
		vec2 way = normalize(there.xz - here.xz + vec2(0.0001, 0.0));
		float beat = mode == 0 ? sin(TIME * 17.0 + p * 40.0) * 1.05 + 0.25 : sin(TIME * 5.0 + p * 40.0) * 0.5 * smoothstep(-0.3, 0.6, sin(t * 0.8 + p * 9.0)) + 0.16;
		float far = abs(UV.x);
		vec3 v = VERTEX * size;
		v.y += sin(beat) * far * size;
		v.x = sign(VERTEX.x) * (abs(VERTEX.x) - far + cos(beat) * far) * size;
		if (mode == 1) {
			float lean = 0.35;
			v = vec3(v.x * cos(lean) - v.y * sin(lean), v.x * sin(lean) + v.y * cos(lean), v.z);
		}
		VERTEX = here + vec3(v.x * way.y + v.z * way.x, v.y, -v.x * way.x + v.z * way.y);
		NORMAL = normalize(vec3(0.0, 1.0, 0.0));
	} else if (mode == 2) {
		float lap = 124.0;
		float run = t * 3.4 + 0.8 * sin(t * 0.9);
		float roll = run / (0.42 * size);
		vec3 v = VERTEX * size;
		v.xy = vec2(v.x * cos(roll) + v.y * sin(roll), -v.x * sin(roll) + v.y * cos(roll));
		NORMAL.xy = vec2(NORMAL.x * cos(roll) + NORMAL.y * sin(roll), -NORMAL.x * sin(roll) + NORMAL.y * cos(roll));
		VERTEX = v + vec3(mod(run + p * lap, lap) - lap * 0.5, 0.42 * size + abs(sin(t * 2.6 + p * 7.0)) * 0.35, sin(t * 0.35 + p * 30.0) * 3.0);
	} else if (mode == 4) {
		float c = fract(t * 0.22);
		float s = size * smoothstep(0.0, 0.3, c) * smoothstep(1.0, 0.45, c) * 1.2;
		VERTEX = VERTEX * s + vec3(sin(t * 1.3 + p * 20.0) * 0.3 * c, 0.1 + c * 2.1, c * 0.5);
	} else {
		float c = fract(t * 0.35);
		float s = size * smoothstep(0.0, 0.75, c) * (1.0 - step(0.86, c)) * (1.0 + 0.08 * sin(TIME * 9.0 + p * 30.0));
		VERTEX = VERTEX * vec3(s, s * mix(0.35, 0.85, c), s);
	}
}
void fragment() {
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * tint;
	ALBEDO = c;
	EMISSION = c * glow * (0.4 + 0.6 * COLOR.a);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
}
