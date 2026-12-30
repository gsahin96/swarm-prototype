class_name MotionClips
extends Resource
## Baked character motion for CharacterRig's 16 bones.
## Rotations are relative to the character, not to the parent bone: upper and lower body can then
## come from different clips without the hips throwing off the aim.

## name -> {frames, fps, rot (frames * 16 quaternions as xyzw), hip (offset of the hips per frame), speed}
@export var clips: Dictionary = {}


func length(clip: StringName) -> float:
	var c: Dictionary = clips[clip]
	return float(c["frames"] - 1) / float(c["fps"])


## Writes 16 rotations at `time` into `out` and returns the hip offset.
func sample(clip: StringName, time: float, looped: bool, out: Array[Quaternion]) -> Vector3:
	var c: Dictionary = clips[clip]
	var rot: PackedFloat32Array = c["rot"]
	var hip: PackedVector3Array = c["hip"]
	var last: int = c["frames"] - 1
	var f := time * float(c["fps"])
	f = fposmod(f, float(last)) if looped else clampf(f, 0.0, float(last))
	var a := int(f)
	var b := mini(a + 1, last)
	var k := f - a
	for i in CharacterRig.BONES:
		var p := (a * CharacterRig.BONES + i) * 4
		var q := (b * CharacterRig.BONES + i) * 4
		out[i] = Quaternion(rot[p], rot[p + 1], rot[p + 2], rot[p + 3]).slerp(Quaternion(rot[q], rot[q + 1], rot[q + 2], rot[q + 3]), k)
	return hip[a].lerp(hip[b], k)
