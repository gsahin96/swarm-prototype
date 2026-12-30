class_name Exact
extends RefCounted
## Angles that come out the same on every computer.
## sin(), cos(), atan2() and pow() belong to the system and may differ in the last digit between
## processors; in co-op every computer runs the rules itself, so the rules only use + - * / and sqrt.


static func sine(a: float) -> float:
	a -= TAU * floorf(a / TAU + 0.5)            # -PI .. PI
	if a > PI * 0.5:
		a = PI - a
	elif a < -PI * 0.5:
		a = -PI - a
	var s := a * a
	return a * (1.0 + s * (-1.0 / 6.0 + s * (1.0 / 120.0 + s * (-1.0 / 5040.0 + s * (1.0 / 362880.0 - s / 39916800.0)))))


static func cosine(a: float) -> float:
	return sine(a + PI * 0.5)


## The angle of (x, y), within a hundredth of a degree.
static func atan2_of(y: float, x: float) -> float:
	var ax := absf(x)
	var ay := absf(y)
	var big := maxf(ax, ay)
	if big == 0.0:
		return 0.0
	var a := minf(ax, ay) / big
	var s := a * a
	var r := a * (0.99997726 + s * (-0.33262347 + s * (0.19354346 + s * (-0.11643287 + s * (0.05265332 - s * 0.01172120)))))
	if ay > ax:
		r = PI * 0.5 - r
	if x < 0.0:
		r = PI - r
	return -r if y < 0.0 else r


## Characters face +Z at yaw 0.
static func yaw_of(v: Vector2) -> float:
	return atan2_of(v.x, v.y)


static func facing(yaw: float) -> Vector2:
	return Vector2(sine(yaw), cosine(yaw))


static func from_angle(a: float) -> Vector2:
	return Vector2(cosine(a), sine(a))


static func turned(v: Vector2, a: float) -> Vector2:
	var s := sine(a)
	var c := cosine(a)
	return Vector2(v.x * c - v.y * s, v.x * s + v.y * c)


static func angle_between(a: Vector2, b: Vector2) -> float:
	return absf(atan2_of(a.cross(b), a.dot(b)))
