extends PathFollow3D

@export var speed: float = 12.0
@export var vehicle_color: Color = Color(0.88, 0.22, 0.20)
@export var vehicle_type: int = 0 # 0=Sedan, 1=Van/Angkot, 2=BoxTruck
@export var start_ratio: float = 0.0

@onready var body_mesh: MeshInstance3D = $VehicleRoot/Chassis
@onready var cabin_mesh: MeshInstance3D = $VehicleRoot/Cabin
@onready var vehicle_root: Node3D = $VehicleRoot
@onready var hit_area: Area3D = $VehicleRoot/HitArea
@onready var traffic_audio_3d: AudioStreamPlayer3D = $VehicleRoot/TrafficAudio3D


func _ready() -> void:
	progress_ratio = start_ratio
	var mat := StandardMaterial3D.new()
	mat.albedo_color = vehicle_color
	mat.roughness = 0.45
	if body_mesh:
		body_mesh.material_override = mat
	if cabin_mesh and vehicle_type != 2:
		var cab_mat := StandardMaterial3D.new()
		cab_mat.albedo_color = vehicle_color.darkened(0.15)
		cabin_mesh.material_override = cab_mat

	match vehicle_type:
		1: # Van / Angkot
			if cabin_mesh:
				cabin_mesh.scale = Vector3(1.0, 1.35, 1.75)
				cabin_mesh.position = Vector3(0, 1.15, 0)
		2: # Box Truck
			vehicle_root.scale = Vector3(1.15, 1.2, 1.25)
			if cabin_mesh:
				cabin_mesh.scale = Vector3(1.05, 1.5, 1.45)
				cabin_mesh.position = Vector3(0, 1.25, 0.4)

	if hit_area:
		hit_area.body_entered.connect(_on_hit_area_body_entered)

	if traffic_audio_3d and traffic_audio_3d.stream is AudioStreamWAV:
		var wav := (traffic_audio_3d.stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		traffic_audio_3d.stream = wav
		traffic_audio_3d.pitch_scale = randf_range(0.85, 1.25)
		traffic_audio_3d.play()


func _physics_process(delta: float) -> void:
	progress += speed * delta


func _on_hit_area_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("apply_hit"):
		var kb := body.global_position - global_position
		if kb.length_squared() < 0.01:
			kb = Vector3.RIGHT
		body.apply_hit(kb, "traffic")
