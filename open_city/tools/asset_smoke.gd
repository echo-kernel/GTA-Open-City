extends SceneTree

const HUMAN_PATHS := [
	"res://assets/realistic_human.glb",
	"res://assets/road_worker.glb",
	"res://assets/hiker.glb",
	"res://assets/dog_walker.glb"
]
const WORLD_MODELS := [
	"res://assets/city_building.glb",
	"res://assets/office_tower.glb",
	"res://assets/apartment_block.glb",
	"res://assets/roadside_diner.glb",
	"res://assets/roadside_motel.glb",
	"res://assets/indian_apartment.glb",
	"res://assets/indian_market.glb",
	"res://assets/city_hospital.glb",
	"res://assets/modern_gas_station.glb",
	"res://assets/city_car.glb",
	"res://assets/city_street_lamp.glb",
	"res://assets/indian_police_car.glb",
	"res://assets/ambulance.glb",
	"res://assets/police_helicopter.glb",
	"res://assets/police_motorcycle.glb",
	"res://assets/city_bus.glb",
	"res://assets/military_truck.glb"
]

func _initialize() -> void:
	var failed := false
	for path in HUMAN_PATHS + WORLD_MODELS:
		var packed := load(path) as PackedScene
		if packed == null:
			push_error("ASSET_SMOKE_FAILED: could not load " + path)
			failed = true
			continue
		var instance := packed.instantiate()
		if instance == null:
			push_error("ASSET_SMOKE_FAILED: could not instantiate " + path)
			failed = true
			continue
		if not validate_mesh_nodes(instance, path):
			failed = true
		if path == "res://assets/city_car.glb":
			for part_name in ["wheel_FL", "wheel_FR", "wheel_RL", "wheel_RR", "steer_FL", "steer_FR"]:
				if find_named_node(instance, part_name) == null:
					push_error("ASSET_SMOKE_FAILED: missing car part " + part_name)
					failed = true
		if path in HUMAN_PATHS:
			var animation_player := find_animation_player(instance)
			if animation_player == null:
				push_error("ASSET_SMOKE_FAILED: missing AnimationPlayer in " + path)
				failed = true
			else:
				var clips := animation_player.get_animation_list()
				if not clips.has("idle") or not clips.has("walk"):
					push_error("ASSET_SMOKE_FAILED: idle/walk clips missing in " + path + ": " + str(clips))
					failed = true
		instance.free()
	if failed:
		quit(1)
	else:
		print("ASSET_SMOKE_OK: all 21 world, character and vehicle GLB assets loaded; meshes, humanoid rigs and clips verified.")
		quit(0)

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

func validate_mesh_nodes(node: Node, asset_path: String) -> bool:
	var valid := true
	if node is MeshInstance3D and (node as MeshInstance3D).mesh == null:
		push_error("ASSET_SMOKE_FAILED: null mesh node " + node.name + " in " + asset_path)
		valid = false
	for child in node.get_children():
		if not validate_mesh_nodes(child, asset_path):
			valid = false
	return valid
