shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_test_disabled, depth_draw_never;
// The sign over somebody's head that says which square is his.
#include "signs.gdshaderinc"
instance uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.3);
instance uniform int sign = 1;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float d = sign_at(p * 1.45, sign);
	float mark = smoothstep(0.04, -0.02, d);
	float rim_line = smoothstep(0.07, 0.03, abs(r - 0.88));
	ALBEDO = mix(tint * 0.28, mix(tint * 1.3, vec3(1.5), 0.25), clamp(mark + rim_line, 0.0, 1.0));
	ALPHA = smoothstep(0.97, 0.93, r) * 0.95;
}
