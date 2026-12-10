extends Node3D

@export var chase_speed := 12.0
var target: Node3D
var game_world: Node
var hit_cooldown := 0.0

func _process(delta: float) -> void:
	if game_world == null or target == null:
		return
	var wanted: int = int(game_world.get("wanted_level"))
	if wanted <= 0:
		return
	var active_vehicle: Node3D = target.get("active_vehicle")
	var chase_target: Node3D = active_vehicle if active_vehicle != null else target
	var destination := chase_target.global_position
	var offset := destination - global_position
	var distance := offset.length()
	if distance > 2.5:
		var direction := offset.normalized()
		global_position += direction * chase_speed * (1.0 + float(wanted) * 0.12) * delta
		look_at(Vector3(destination.x, global_position.y, destination.z), Vector3.UP)
	elif hit_cooldown <= 0.0 and active_vehicle == null:
		target.call("take_damage", 12.0)
		hit_cooldown = 2.0
	hit_cooldown = maxf(0.0, hit_cooldown - delta)
