// The colours of everything that bursts, burns or leaves a mark, in the order of Effects.TONES:
// 0 arcane, 1 fire, 2 leaf, 3 dust, 4 frost, 5 holy, 6 shadow, 7 poison, 8 spirit, 9 the enemies', 10 star, 11 blood (violet: it is ours).
// Only the enemies' is red. Our fire is golden, see Sides.
// HOT is the heart of it, MID its colour, ASH what is left when it cools.
const vec3 HOT[12] = { vec3(0.75, 0.95, 1.0), vec3(1.0, 0.8, 0.12), vec3(0.8, 1.0, 0.35), vec3(0.74, 0.62, 0.42), vec3(0.85, 0.98, 1.0),
		vec3(1.0, 0.93, 0.6), vec3(0.66, 0.55, 1.0), vec3(0.8, 1.0, 0.25), vec3(0.75, 1.0, 0.92), vec3(1.0, 0.3, 0.22), vec3(0.94, 0.93, 1.0), vec3(0.95, 0.7, 1.0) };
const vec3 MID[12] = { vec3(0.1, 0.42, 1.0), vec3(1.0, 0.42, 0.0), vec3(0.14, 0.62, 0.06), vec3(0.4, 0.3, 0.17), vec3(0.2, 0.62, 1.0),
		vec3(1.0, 0.64, 0.12), vec3(0.23, 0.06, 1.0), vec3(0.2, 0.6, 0.02), vec3(0.02, 0.7, 0.55), vec3(0.95, 0.015, 0.03), vec3(0.42, 0.3, 1.0), vec3(0.5, 0.05, 0.85) };
const vec3 ASH[12] = { vec3(0.02, 0.045, 0.17), vec3(0.035, 0.024, 0.008), vec3(0.02, 0.09, 0.015), vec3(0.17, 0.13, 0.08), vec3(0.3, 0.55, 0.8),
		vec3(0.75, 0.48, 0.14), vec3(0.014, 0.007, 0.06), vec3(0.015, 0.06, 0.008), vec3(0.006, 0.075, 0.08), vec3(0.075, 0.004, 0.008), vec3(0.1, 0.08, 0.24), vec3(0.06, 0.006, 0.12) };
