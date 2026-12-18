extends CharacterBody3D

signal player_hit(source: String)

@export var max_speed: float = 22.0
@export var boost_speed: float = 31.0
@export var reverse_speed: float = 9.0
@export var acceleration: float = 26.0
@export var turn_speed: float = 2.6
@export var gravity: float = 24.0
@export var offroad_speed_multiplier: float = 0.48

const PAVED_RECTS: Array[Rect2] = [
	Rect2(-106, 54.2, 212, 11.6),     # OuterSouth z=60
	Rect2(-106, -105.8, 212, 11.6),   # OuterNorth z=-100
	Rect2(-106, 14.2, 212, 11.6),     # InnerSouth z=20
	Rect2(-106, -55.8, 212, 11.6),    # InnerNorth z=-50
	Rect2(-105.8, -106, 11.6, 172),   # OuterWest x=-100
	Rect2(94.2, -106, 11.6, 172),     # OuterEast x=100
	Rect2(-55.8, -106, 11.6, 172),    # InnerWest x=-50
	Rect2(44.2, -106, 11.6, 172),     # InnerEast x=50
	Rect2(-90, 109, 180, 14),         # RoadGenerator boulevard z=116
	Rect2(-4.5, -116, 9.0, 210),      # Central Spine + Depot Alley + Pujasera Utara
	Rect2(-116, -22.5, 232, 9.0),     # Cross Avenue + PakBudi, MasJoko, PasarBarat, KlinikTimur
	Rect2(-10.5, 78, 21, 16),         # Depot ADIN CRYSTAL loading apron
	Rect2(-28.5, 8.5, 9, 13),         # BuSari driveway
	Rect2(19.5, 8.5, 9, 13),          # EsTeh driveway
	Rect2(-26.5, -51, 9, 15),         # PakRT driveway
	Rect2(17.5, -51, 9, 15),          # Minimarket driveway
	Rect2(-40.5, -70, 9, 21),         # KafeUtara driveway
	Rect2(31.5, -70, 9, 21),          # RestoBahari driveway
	Rect2(-46.5, 59, 9, 13),          # BakmiSelatan driveway
	Rect2(-86.5, -116, 9, 17),        # HotelBarat driveway
	Rect2(77.5, -116, 9, 17)          # MallTimur driveway
]

var current_speed: float = 0.0
var boost_stamina: float = 100.0
var is_boosting: bool = false
var is_offroad: bool = false
var invuln_timer: float = 0.0
var shake_timer: float = 0.0
var controls_enabled: bool = true

@onready var body_pivot: Node3D = $BodyPivot
@onready var front_wheel: MeshInstance3D = $BodyPivot/FrontWheel
@onready var rear_wheel: MeshInstance3D = $BodyPivot/RearWheel
@onready var ice_cubes: Array[Node3D] = [
	$BodyPivot/IceBox/IceCube1,
	$BodyPivot/IceBox/IceCube2,
	$BodyPivot/IceBox/IceCube3
]
@onready var melt_particles: GPUParticles3D = $BodyPivot/IceBox/MeltParticles
@onready var mud_particles: GPUParticles3D = $BodyPivot/MudParticles
@onready var nos_flame_outer: MeshInstance3D = $BodyPivot/NosExhaust/NosFlameOuter
@onready var nos_flame_inner: MeshInstance3D = $BodyPivot/NosExhaust/NosFlameInner
@onready var nos_fire_particles: GPUParticles3D = $BodyPivot/NosExhaust/NosFireParticles
@onready var nos_light: OmniLight3D = $BodyPivot/NosExhaust/NosLight
@onready var delivery_arrow: Node3D = $DeliveryArrow
@onready var arrow_mesh: MeshInstance3D = $DeliveryArrow/ArrowMesh
@onready var camera_rig: Node3D = $CameraRig
@onready var camera: Camera3D = $CameraRig/Camera3D
@onready var engine_audio: AudioStreamPlayer = $EngineAudio

var arrow_mat: StandardMaterial3D
var base_cam_pos: Vector3


func _ready() -> void:
	add_to_group("player")
	if arrow_mesh and arrow_mesh.get_surface_override_material_count() > 0:
		arrow_mat = arrow_mesh.get_active_material(0) as StandardMaterial3D
	if camera:
		base_cam_pos = camera.position
	if engine_audio and engine_audio.stream is AudioStreamWAV:
		var wav := engine_audio.stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		engine_audio.play()


func _physics_process(delta: float) -> void:
	if invuln_timer > 0.0:
		invuln_timer -= delta
		body_pivot.visible = int(invuln_timer * 14.0) % 2 == 0
		if invuln_timer <= 0.0:
			body_pivot.visible = true

	if shake_timer > 0.0:
		shake_timer -= delta
		if camera:
			camera.position = base_cam_pos + Vector3(
				randf_range(-0.25, 0.25),
				randf_range(-0.2, 0.2),
				0.0
			)
	elif camera:
		camera.position = camera.position.lerp(base_cam_pos, 10.0 * delta)

	var throttle := 0.0
	var steer := 0.0
	if controls_enabled:
		throttle = Input.get_axis("move_backward", "move_forward")
		steer = Input.get_axis("turn_right", "turn_left")

	var wants_boost := controls_enabled and Input.is_action_pressed("boost") and throttle > 0.1
	if wants_boost and boost_stamina > 2.0:
		is_boosting = true
		boost_stamina = maxf(0.0, boost_stamina - 34.0 * delta)
	else:
		is_boosting = false
		boost_stamina = minf(100.0, boost_stamina + 18.0 * delta)

	is_offroad = not _is_on_paved_road(global_position)
	var surface_mult := offroad_speed_multiplier if is_offroad else 1.0

	var target_max := (boost_speed if is_boosting else max_speed) * surface_mult
	var target_vel := 0.0
	if throttle > 0.0:
		target_vel = throttle * target_max
	elif throttle < 0.0:
		target_vel = throttle * reverse_speed * surface_mult

	var accel_base := acceleration * (0.78 if is_offroad else 1.0)
	var accel_rate := accel_base if absf(target_vel) > absf(current_speed) else accel_base * 0.85
	current_speed = move_toward(current_speed, target_vel, accel_rate * delta)

	var speed_factor := clampf(absf(current_speed) / 8.0, 0.35, 1.0)
	var reverse_sign := -1.0 if current_speed < -0.5 else 1.0
	rotate_y(steer * turn_speed * speed_factor * reverse_sign * delta)

	var forward := -transform.basis.z
	velocity.x = forward.x * current_speed
	velocity.z = forward.z * current_speed

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	move_and_slide()

	# Visual lean, off-road mud bump, wheel spin, NOS fire & FOV
	var target_lean := -steer * 0.24 * clampf(absf(current_speed) / max_speed, 0.0, 1.0)
	body_pivot.rotation.z = lerpf(body_pivot.rotation.z, target_lean, 8.0 * delta)

	var moving_offroad := is_offroad and absf(current_speed) > 1.2
	if moving_offroad:
		body_pivot.position.y = sin(Time.get_ticks_msec() * 0.045) * 0.045
	else:
		body_pivot.position.y = lerpf(body_pivot.position.y, 0.0, 12.0 * delta)

	if mud_particles:
		mud_particles.emitting = moving_offroad

	if nos_flame_outer and nos_flame_inner and nos_fire_particles and nos_light:
		nos_flame_outer.visible = is_boosting
		nos_flame_inner.visible = is_boosting
		nos_light.visible = is_boosting
		nos_fire_particles.emitting = is_boosting
		if is_boosting:
			var flicker := 0.88 + 0.35 * sin(Time.get_ticks_msec() * 0.06) + randf_range(-0.08, 0.14)
			nos_flame_outer.scale = Vector3(1.0, flicker, 1.0)
			nos_flame_inner.scale = Vector3(1.0, flicker * 0.95, 1.0)

	var wheel_spin := current_speed * delta * 2.4
	if front_wheel:
		front_wheel.rotate_x(-wheel_spin)
	if rear_wheel:
		rear_wheel.rotate_x(-wheel_spin)

	if camera:
		var target_fov := 76.0 if is_boosting else 66.0 + clampf(absf(current_speed) / max_speed, 0.0, 1.0) * 5.0
		camera.fov = lerpf(camera.fov, target_fov, 6.0 * delta)

	if engine_audio:
		var speed_ratio := clampf(absf(current_speed) / boost_speed, 0.0, 1.0)
		engine_audio.pitch_scale = lerpf(0.85, 1.85, speed_ratio)
		engine_audio.volume_db = -18.0 if not controls_enabled else lerpf(-16.0, -7.0, speed_ratio)


func _is_on_paved_road(pos: Vector3) -> bool:
	var p := Vector2(pos.x, pos.z)
	for r in PAVED_RECTS:
		if r.has_point(p):
			return true
	return false


func update_ice_visuals(ice_count: int, freshness: float) -> void:
	var frac := clampf(freshness / 100.0, 0.22, 1.0)
	for i in range(ice_cubes.size()):
		var cube := ice_cubes[i]
		if cube == null:
			continue
		cube.visible = i < ice_count
		if i == ice_count - 1:
			cube.scale = Vector3.ONE * frac
		else:
			cube.scale = Vector3.ONE

	if melt_particles:
		melt_particles.emitting = ice_count > 0 and freshness < 95.0


func update_waypoint_arrow(target_pos: Vector3, is_depot: bool) -> void:
	if delivery_arrow == null:
		return
	var flat_target := Vector3(target_pos.x, delivery_arrow.global_position.y, target_pos.z)
	if delivery_arrow.global_position.distance_squared_to(flat_target) > 0.1:
		delivery_arrow.look_at(flat_target, Vector3.UP)
	if arrow_mat:
		if is_depot:
			arrow_mat.albedo_color = Color(0.15, 0.78, 1.0)
			arrow_mat.emission = Color(0.15, 0.78, 1.0)
		else:
			arrow_mat.albedo_color = Color(1.0, 0.85, 0.12)
			arrow_mat.emission = Color(1.0, 0.85, 0.12)


func apply_hit(knockback_dir: Vector3, source: String) -> void:
	if invuln_timer > 0.0 or not controls_enabled:
		return
	invuln_timer = 1.5
	shake_timer = 0.32
	current_speed = -6.0
	var kb := Vector3(knockback_dir.x, 0.0, knockback_dir.z).normalized()
	velocity.x = kb.x * 14.0
	velocity.z = kb.z * 14.0
	player_hit.emit(source)


func reset_to_start(pos: Vector3, rot_y: float) -> void:
	global_position = pos
	rotation = Vector3(0.0, rot_y, 0.0)
	velocity = Vector3.ZERO
	current_speed = 0.0
	boost_stamina = 100.0
	invuln_timer = 0.0
	shake_timer = 0.0
	controls_enabled = true
	body_pivot.visible = true
	body_pivot.rotation = Vector3.ZERO
