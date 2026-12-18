extends Node3D

const TREE_PRESET_PATH := "res://addons/cosmo_tree_gen/presets/low_poly_tree.tres"
const BUSH_PRESET_PATH := "res://addons/cosmo_tree_gen/presets/low_poly_bush.tres"

const TREE_POSITIONS: Array[Vector3] = [
	Vector3(-14, 0, 82),
	Vector3(14, 0, 82),
	Vector3(-64, 0, 34),
	Vector3(64, 0, 34),
	Vector3(-64, 0, -6),
	Vector3(64, 0, -6),
	Vector3(-64, 0, -34),
	Vector3(64, 0, -34),
	Vector3(-18, 0, -78),
	Vector3(18, 0, -78),
	Vector3(-118, 0, 42),
	Vector3(118, 0, 42),
	Vector3(-118, 0, 6),
	Vector3(118, 0, 6),
	Vector3(-118, 0, -68),
	Vector3(118, 0, -68),
	Vector3(-118, 0, -118),
	Vector3(118, 0, -118),
	Vector3(-42, 0, -118),
	Vector3(42, 0, -118),
	Vector3(-74, 0, 78),
	Vector3(74, 0, 78)
]

const BUSH_POSITIONS: Array[Vector3] = [
	Vector3(-10, 0, 92),
	Vector3(10, 0, 92),
	Vector3(-14, 0, 4),
	Vector3(14, 0, 4),
	Vector3(-16, 0, -28),
	Vector3(16, 0, -28),
	Vector3(-34, 0, -42),
	Vector3(34, 0, -42),
	Vector3(-74, 0, 44),
	Vector3(74, 0, 44),
	Vector3(-74, 0, -74),
	Vector3(74, 0, -74),
	Vector3(-112, 0, -34),
	Vector3(112, 0, -34),
	Vector3(-24, 0, 72),
	Vector3(24, 0, 72)
]


func _ready() -> void:
	var tree_preset := load(TREE_PRESET_PATH) as CosmoTreePreset
	var bush_preset := load(BUSH_PRESET_PATH) as CosmoTreePreset

	if tree_preset:
		for i in range(TREE_POSITIONS.size()):
			var tree := CosmoTreeGen.new()
			tree.name = "CosmoTree_%d" % (i + 1)
			tree.auto_generate = false
			tree.noise_seed = 100 + i * 17
			tree.collision_type = CosmoTreeGen.CollisionType.SIMPLE_CONVEX
			tree.foliage_collision_type = CosmoTreeGen.FoliageCollisionType.NONE
			tree.position = TREE_POSITIONS[i]
			tree.rotation.y = float(i) * 0.85
			tree.scale = Vector3.ONE * (0.95 + float(i % 3) * 0.14)
			add_child(tree)
			tree.apply_preset(tree_preset)
			tree.generate()

	if bush_preset:
		for i in range(BUSH_POSITIONS.size()):
			var bush := CosmoTreeGen.new()
			bush.name = "CosmoBush_%d" % (i + 1)
			bush.auto_generate = false
			bush.noise_seed = 500 + i * 23
			bush.collision_type = CosmoTreeGen.CollisionType.NONE
			bush.foliage_collision_type = CosmoTreeGen.FoliageCollisionType.NONE
			bush.position = BUSH_POSITIONS[i]
			bush.rotation.y = float(i) * 1.1
			bush.scale = Vector3.ONE * (0.8 + float(i % 2) * 0.25)
			add_child(bush)
			bush.apply_preset(bush_preset)
			bush.generate()
