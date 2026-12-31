shader_type canvas_item;
// The world loses its colour while you are down.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float strength = 0.0;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(mix(c, vec3(g) * 0.85, strength), 1.0);
}
