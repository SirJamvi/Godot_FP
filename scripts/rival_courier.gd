extends CharacterBody3D

signal order_stolen(rival: Node3D, house: Node3D)

@export var move_speed: float = 14.5
@export var turn_speed: float = 7.0
@export var rival_name: String = "Kurir Rival"
@export var gravity: float = 24.0

var target_house: Node3D = null
var target_pos: Vector3 = Vector3.ZERO
var waypoints: PackedVector3Array = PackedVector3Array()
var waypoint_idx: int = 0
var stall_timer: float = 0.0
var cooldown_timer: float = 0.0
var home_pos: Vector3 = Vector3.ZERO
var gps_nav: Node3D = null

@onready var body_pivot: Node3D = $BodyPivot
@onready var front_wheel: MeshInstance3D = $BodyPivot/FrontWheel
@onready var rear_wheel: MeshInstance3D = $BodyPivot/RearWheel
@onready var hit_area: Area3D = $HitArea
@onready var rival_audio_3d: AudioStreamPlayer3D = $RivalAudio3D


func _ready() -> void:
	home_pos = global_position
	gps_nav = get_node_or_null("../../GPSNavigator")
	if hit_area:
		hit_area.body_entered.connect(_on_hit_area_entered)
	if rival_audio_3d and rival_audio_3d.stream is AudioStreamWAV:
		var wav := (rival_audio_3d.stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		rival_audio_3d.stream = wav
		rival_audio_3d.pitch_scale = randf_range(1.15, 1.35)
		rival_audio_3d.play()


func set_target(pos: Vector3, active_house_node: Node3D) -> void:
	target_house = active_house_node
	target_pos = pos
	_recompute_path(pos)


func _recompute_path(dest: Vector3) -> void:
	if gps_nav == null:
		gps_nav = get_node_or_null("../../GPSNavigator")
	if gps_nav and gps_nav.has_method("get_road_path"):
		waypoints = gps_nav.get_road_path(global_position, dest)
	else:
		waypoints = PackedVector3Array([dest])
	waypoint_idx = 0


func _physics_process(delta: float) -> void:
	if stall_timer > 0.0:
		stall_timer -= delta
		velocity.x = 0.0
		velocity.z = 0.0
	elif cooldown_timer > 0.0:
		cooldown_timer -= delta
		_follow_waypoints(delta, move_speed * 0.75)
	elif target_house != null and is_instance_valid(target_house):
		_follow_waypoints(delta, move_speed)
		var flat_dist := Vector2(global_position.x - target_pos.x, global_position.z - target_pos.z).length()
		if flat_dist <= 4.3:
			var stolen_house := target_house
			target_house = null
			cooldown_timer = 3.0
			_recompute_path(home_pos)
			order_stolen.emit(self, stolen_house)
	else:
		_follow_waypoints(delta, move_speed * 0.65)

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	move_and_slide()

	var spd := Vector2(velocity.x, velocity.z).length()
	if front_wheel:
		front_wheel.rotate_x(-spd * delta * 2.4)
	if rear_wheel:
		rear_wheel.rotate_x(-spd * delta * 2.4)


func _follow_waypoints(delta: float, spd: float) -> void:
	if waypoints.is_empty() or waypoint_idx >= waypoints.size():
		velocity.x = 0.0
		velocity.z = 0.0
		return

	var wp := waypoints[waypoint_idx]
	var dir := Vector3(wp.x - global_position.x, 0.0, wp.z - global_position.z)
	if dir.length() < 2.2:
		waypoint_idx += 1
		if waypoint_idx >= waypoints.size():
			velocity.x = 0.0
			velocity.z = 0.0
			return
		wp = waypoints[waypoint_idx]
		dir = Vector3(wp.x - global_position.x, 0.0, wp.z - global_position.z)

	if dir.length_squared() > 0.04:
		dir = dir.normalized()
		velocity.x = dir.x * spd
		velocity.z = dir.z * spd
		var target_yaw := atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, turn_speed * delta)


func _on_hit_area_entered(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("apply_hit"):
		var kb := body.global_position - global_position
		if kb.length_squared() < 0.01:
			kb = Vector3.RIGHT
		body.apply_hit(kb, "rival")
		stall_timer = 1.8
