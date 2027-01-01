class_name GuideView
extends Node3D
## Commander Aybars, who walks the map and fights along. He borrows a hero's skeleton and steps.

var skeleton: Skeleton3D
var motion := HeroMotion.new()
var state := PlayerState.new()          ## never in the game, only to move the legs
var rig := Node3D.new()
var cape := CapeMotion.new()


func _ready() -> void:
	add_child(rig)
	rig.scale = Vector3.ONE * 1.2
	skeleton = CharacterRig.hero_skeleton()
	rig.add_child(skeleton)
	var body := MeshInstance3D.new()
	body.mesh = CharacterRig.model("commander")
	body.material_override = Models.painted(0.12)
	skeleton.add_child(body)
	body.skin = skeleton.create_skin_from_rest_transforms()
	body.skeleton = NodePath("..")


func render(sim: RunSim, fraction: float, dt: float) -> void:
	visible = not sim.throne                     # he waits on the map: the king is not his business
	var at := sim.guide_was.lerp(sim.guide, fraction)
	position = Vector3(at.x, 0, at.y)
	state.prev_pos = sim.guide_was
	state.pos = sim.guide
	state.moving = sim.guide.distance_to(sim.guide_was) > 0.001
	var way := sim.guide - sim.guide_was
	if way.length() > 0.001:
		rig.rotation.y = lerp_angle(rig.rotation.y, atan2(way.x, way.y), 1.0 - exp(-8.0 * dt))
	motion.update(state, rig.rotation.y, false, dt)
	cape.update(position, rig.rotation.y, dt)
	CharacterRig.apply_pose(skeleton, motion.pose, motion.hip, cape.cape, cape.hem)
