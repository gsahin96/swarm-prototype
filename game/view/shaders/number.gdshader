shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;
// INSTANCE_CUSTOM = value, birth time, size, style (0 damage, 1 critical, 2 healing, 3 gold).
global uniform float horde_time;
#include "calm.gdshaderinc"
uniform sampler2D digits : hint_default_transparent, filter_linear, repeat_disable;
varying flat int value;
varying flat int ndig;
varying float age;
varying flat int style;
void vertex() {
	style = int(INSTANCE_CUSTOM.w + 0.5);
	value = min(int(INSTANCE_CUSTOM.x + 0.5), 9999);
	ndig = value >= 1000 ? 4 : (value >= 100 ? 3 : (value >= 10 ? 2 : 1));
	age = horde_time - INSTANCE_CUSTOM.y;
	float size = mix(1.15, 0.9, fray.z) * INSTANCE_CUSTOM.z * (1.0 + 0.5 * clamp(1.0 - age * 8.0, 0.0, 1.0));
	VERTEX *= size;
	VERTEX.x *= float(ndig) * 0.4;
	VERTEX.y += age * 1.8;
	if (age < 0.0 || age > 0.65) {
		VERTEX = vec3(0.0);
	}
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float x = UV.x * float(ndig);
	int place = ndig - 1 - min(int(x), ndig - 1);
	int d = value;
	for (int i = 0; i < place; i++) {
		d /= 10;
	}
	vec4 g = texture(digits, vec2((float(d % 10) + 0.5 + (fract(x) - 0.5) * 0.56) / 10.0, UV.y));
	vec3 tint = style == 1 ? vec3(1.0, 0.68, 0.02) : (style == 2 ? vec3(0.35, 1.0, 0.4) : (style == 3 ? vec3(1.0, 0.84, 0.42) : vec3(1.0, 0.96, 0.82)));
	ALBEDO = g.rgb * tint * mix(1.0, 0.85, fray.z);
	ALPHA = g.a * clamp((0.65 - age) * 5.0, 0.0, 1.0) * mix(1.0, 0.8, fray.z) * leave(SCREEN_UV);
}
