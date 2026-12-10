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
	"res://assets/city_car.glb"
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
		print("ASSET_SMOKE_OK: all 10 world and character GLB assets loaded; humanoid rigs and clips verified.")
		quit(0)

func find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := find_animation_player(child)
		if found != null:
			return found
	return null
