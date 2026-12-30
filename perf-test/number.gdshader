shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;
global uniform float horde_time;
uniform sampler2D digits : filter_linear, repeat_disable;
varying flat int value;
varying flat int ndig;
varying float age;
void vertex() {
	value = int(INSTANCE_CUSTOM.x);
	ndig = value >= 100 ? 3 : (value >= 10 ? 2 : 1);
	age = horde_time - INSTANCE_CUSTOM.y;
	VERTEX.x *= float(ndig) * 0.6;
	VERTEX.y += age * 2.0;
	if (age < 0.0 || age > 0.8) {
		VERTEX = vec3(0.0);
	}
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float x = UV.x * float(ndig);
	int idx = min(int(x), ndig - 1);
	int place = ndig - 1 - idx;
	int d = place == 2 ? value / 100 : (place == 1 ? value / 10 : value);
	vec4 g = texture(digits, vec2((float(d % 10) + fract(x)) / 10.0, UV.y));
	ALBEDO = vec3(1.0, 0.85, 0.3);
	ALPHA = g.a * clamp((0.8 - age) * 4.0, 0.0, 1.0);
}
