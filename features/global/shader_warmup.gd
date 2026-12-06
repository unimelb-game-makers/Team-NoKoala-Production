class_name ShaderWarmup
extends Node

## Scenes whose materials should be compiled up front.
@export var scenes: Array[PackedScene] = []
## How many rendered frames to keep the warm-up instances alive.
@export var frames_to_render := 3
## Distance in front of the camera to place the instances.
@export var distance := 0.5
## Uniform scale for the instances, so they are effectively invisible.
@export var instance_scale := 0.01


func _ready() -> void:
	# The tree is paused during cutscenes; the warm-up still needs to run.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if scenes.is_empty() or DisplayServer.get_name() == "headless":
		return
	_warm_up.call_deferred()


func _warm_up() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return

	var root := Node3D.new()
	root.name = "ShaderWarmupInstances"
	camera.add_child(root)
	root.position = Vector3(0.0, 0.0, -distance)

	var skeletons: Array[Skeleton3D] = []
	for scene in scenes:
		if scene == null:
			continue
		var instance := scene.instantiate()
		_strip_behaviour(instance)
		if instance is Node3D:
			(instance as Node3D).scale = Vector3.ONE * instance_scale
		root.add_child(instance)
		for skeleton in instance.find_children("*", "Skeleton3D", true, false):
			skeleton.process_mode = Node.PROCESS_MODE_ALWAYS
			skeletons.append(skeleton)

	for i in frames_to_render:
		_nudge_skeletons(skeletons, i)
		await RenderingServer.frame_post_draw

	if is_instance_valid(root):
		root.queue_free()


func _nudge_skeletons(skeletons: Array[Skeleton3D], frame: int) -> void:
	var rotation := Quaternion(Vector3.UP, 0.1 * float(frame + 1))
	for skeleton in skeletons:
		if not is_instance_valid(skeleton):
			continue
		for bone in skeleton.get_bone_count():
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_rest(bone).basis.get_rotation_quaternion() * rotation)


## Disables scripts, processing and physics on the warm-up copy so it renders but takes no part
## in gameplay (no grid registration, jobs, collision, etc.).
func _strip_behaviour(node: Node) -> void:
	for child in node.get_children():
		_strip_behaviour(child)
	node.set_script(null)
	node.process_mode = Node.PROCESS_MODE_DISABLED
	if node is CollisionObject3D:
		(node as CollisionObject3D).collision_layer = 0
		(node as CollisionObject3D).collision_mask = 0
