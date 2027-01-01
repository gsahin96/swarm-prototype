// Keeps a fight readable, whatever six evolved weapons of five players do at the same moment. Every effect of a weapon
// goes through softer(), and whatever can hide my own hero also through leave() or thins_out().
// fray: xy = my own hero on the screen (0..1), z = how much is going on (0 quiet .. 1 a late wave), w = width / height.
global uniform vec4 fray;

// What may show of an effect at this place of the screen: nearly nothing right over my own hero, all of it a little further out.
float leave(vec2 screen) {
	return mix(0.06, 1.0, smoothstep(0.035, 0.135, length((screen - fray.xy) * vec2(fray.w, 1.0))));
}

// The same for what is solid and cannot be drawn thinner: some of its pixels are left out, but only once it gets crowded.
bool thins_out(vec2 screen, vec2 pixel) {
	return mix(1.0, leave(screen), smoothstep(0.15, 0.7, fray.z)) < fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
}

// Less glare and a little less colour, the more is going on. Not much less: the colour says whose it is (Sides).
vec3 softer(vec3 c) {
	c *= mix(0.78, 0.4, fray.z);
	return mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))), mix(0.04, 0.13, fray.z));
}
