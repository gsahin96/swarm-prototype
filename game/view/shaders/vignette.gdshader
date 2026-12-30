shader_type canvas_item;
uniform float strength = 0.0;
void fragment() {
	float d = length(UV - vec2(0.5)) * 1.4;
	COLOR = vec4(0.75, 0.03, 0.03, smoothstep(0.45, 1.0, d) * strength);
}
