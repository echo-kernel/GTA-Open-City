extends Node3D

@export var movement_route: PackedVector3Array = PackedVector3Array()
@export var move_speed := 1.4
@export var start_index := 0
var target_index := 0

func _ready() -> void:
	if movement_route.size() >= 2:
		var start := posmod(start_index, movement_route.size())
		global_position = movement_route[start]
		target_index = (start + 1) % movement_route.size()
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
	var offset := movement_route[target_index] - global_position
	offset.y = 0.0
	if offset.length() < 0.8:
		target_index = (target_index + 1) % movement_route.size()
		return
	var direction := offset.normalized()
	global_position += direction * move_speed * delta
	look_at(global_position + direction, Vector3.UP)

func find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := find_animation_player(child)
		if found != null:
			return found
	return null
