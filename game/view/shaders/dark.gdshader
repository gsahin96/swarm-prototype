shader_type canvas_item;
// Night falls: only a circle around the hero stays visible.
uniform vec2 centre = vec2(0.5);
uniform float radius = 0.3;
uniform float strength = 0.0;
uniform float aspect = 1.78;
void fragment() {
	vec2 d = (UV - centre) * vec2(aspect, 1.35);
	COLOR = vec4(0.01, 0.01, 0.04, smoothstep(radius * 0.55, radius, length(d)) * strength);
}
