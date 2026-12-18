extends Area3D

signal player_entered_depot

@onready var crystal_mesh: MeshInstance3D = $CrystalEmblem
@onready var ring_mesh: MeshInstance3D = $GlowRing

var pulse_time: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	pulse_time += delta
	if crystal_mesh:
		crystal_mesh.rotate_y(1.8 * delta)
		crystal_mesh.position.y = 3.2 + sin(pulse_time * 2.5) * 0.25
	if ring_mesh:
		var s := 1.0 + sin(pulse_time * 3.5) * 0.06
		ring_mesh.scale = Vector3(s, 1.0, s)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_entered_depot.emit()
