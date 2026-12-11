extends Node3D

@export var movement_route: PackedVector3Array = PackedVector3Array()
@export var move_speed := 1.4
@export var start_index := 0
var target_index := 0
var wheel_nodes: Array[Node3D] = []

func _ready() -> void:
	if movement_route.size() >= 2:
		var start := posmod(start_index, movement_route.size())
		global_position = movement_route[start]
		global_position.y = 0.0
		target_index = (start + 1) % movement_route.size()
	for part_name in ["wheel_FL", "wheel_FR", "wheel_RL", "wheel_RR"]:
		var wheel := find_named_node(self, part_name) as Node3D
		if wheel != null:
			wheel_nodes.append(wheel)
	var animation_player := find_animation_player(self)
	if animation_player != null:
		var clips := animation_player.get_animation_list()
		var selected := ""
		for clip in clips:
			if "walk" in clip.to_lower() or "run" in clip.to_lower():
				selected = clip
				break
		if selected == "":
			for clip in clips:
				if "idle" in clip.to_lower():
					selected = clip
					break
		if selected != "":
			animation_player.play(selected)

func _process(delta: float) -> void:
	if movement_route.size() < 2:
		return
	# Ambient pedestrians and traffic stay anchored to the road plane.
	global_position.y = 0.0
	var offset := movement_route[target_index] - global_position
	offset.y = 0.0
	if offset.length() < 0.8:
		target_index = (target_index + 1) % movement_route.size()
		return
	var direction := offset.normalized()
	global_position += direction * move_speed * delta
	look_at(global_position + direction, Vector3.UP)
	for wheel in wheel_nodes:
		wheel.rotate_object_local(Vector3.RIGHT, move_speed * delta / 0.36)

func find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := find_animation_player(child)
		if found != null:
			return found
	return null

func find_named_node(node: Node, target_name: String) -> Node:
	if node.name == target_name:
		return node
	for child in node.get_children():
		var found := find_named_node(child, target_name)
		if found != null:
			return found
	return null
