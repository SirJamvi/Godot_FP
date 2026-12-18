extends Node3D

signal order_delivered(house: Node3D)

@export var house_name: String = "Rumah Pelanggan"
@export var wall_texture: Texture2D
@export var roof_color: Color = Color(0.75, 0.30, 0.18)

var is_active_order: bool = false
var pulse_time: float = 0.0

@onready var wall_mesh: MeshInstance3D = $HouseMesh/Walls
@onready var roof_mesh: MeshInstance3D = $HouseMesh/Roof
@onready var drop_zone: Area3D = $DropZone
@onready var beacon_pillar: MeshInstance3D = $DropZone/BeaconPillar
@onready var beacon_ring: MeshInstance3D = $DropZone/BeaconRing
@onready var name_label: Label3D = $NameLabel


func _ready() -> void:
	add_to_group("delivery_houses")
	if wall_mesh and wall_texture:
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = wall_texture
		wall_mesh.material_override = mat
	if roof_mesh:
		var rmat := StandardMaterial3D.new()
		rmat.albedo_texture = load("res://assets/textures/roof_terracotta.png")
		rmat.albedo_color = roof_color
		roof_mesh.material_override = rmat

	if drop_zone:
		drop_zone.body_entered.connect(_on_drop_zone_entered)
	set_order_active(false)


func _process(delta: float) -> void:
	if not is_active_order:
		return
	pulse_time += delta
	if beacon_ring:
		var s := 1.0 + sin(pulse_time * 4.5) * 0.12
		beacon_ring.scale = Vector3(s, 1.0, s)
	if beacon_pillar:
		beacon_pillar.rotate_y(1.2 * delta)


func set_order_active(active: bool) -> void:
	is_active_order = active
	if beacon_pillar:
		beacon_pillar.visible = active
	if beacon_ring:
		beacon_ring.visible = active
	if name_label:
		if active:
			name_label.text = "PESAN ES!\n" + house_name
			name_label.modulate = Color(1.0, 0.92, 0.25)
			name_label.font_size = 54
		else:
			name_label.text = house_name
			name_label.modulate = Color(0.85, 0.92, 1.0, 0.75)
			name_label.font_size = 38


func get_drop_position() -> Vector3:
	if drop_zone:
		return drop_zone.global_position
	return global_position


func _on_drop_zone_entered(body: Node3D) -> void:
	if is_active_order and body.is_in_group("player"):
		order_delivered.emit(self)
