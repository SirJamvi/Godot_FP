extends CharacterBody3D

enum State { PATROL, CHASE, RETURN, COOLDOWN }

@export var patrol_radius: float = 6.0
@export var detect_radius: float = 16.0
@export var leash_radius: float = 28.0
@export var patrol_speed: float = 3.5
@export var chase_speed: float = 12.5
@export var gravity: float = 24.0

var state: State = State.PATROL
var home_position: Vector3
var patrol_target: Vector3
var cooldown_timer: float = 0.0
var anim_time: float = 0.0
var player_ref: Node3D

@onready var alert_label: Label3D = $AlertLabel
@onready var bite_area: Area3D = $BiteArea
@onready var leg_fl: Node3D = $DogBody/LegFL
@onready var leg_fr: Node3D = $DogBody/LegFR
@onready var leg_bl: Node3D = $DogBody/LegBL
@onready var leg_br: Node3D = $DogBody/LegBR
@onready var tail_pivot: Node3D = $DogBody/TailPivot
@onready var bark_audio_3d: AudioStreamPlayer3D = $BarkAudio3D


func _ready() -> void:
	home_position = global_position
	_pick_new_patrol_target()
	if alert_label:
		alert_label.visible = false
	if bite_area:
		bite_area.body_entered.connect(_on_bite_area_entered)


func _physics_process(delta: float) -> void:
	if player_ref == null or not is_instance_valid(player_ref):
		player_ref = get_tree().get_first_node_in_group("player")

	var dist_to_player := INF
	if player_ref:
		dist_to_player = global_position.distance_to(player_ref.global_position)
	var dist_from_home := global_position.distance_to(home_position)

	match state:
		State.PATROL:
			if alert_label:
				alert_label.visible = false
			if player_ref and dist_to_player <= detect_radius and dist_from_home <= leash_radius:
				state = State.CHASE
				_play_bark_sfx()
			else:
				_move_toward_point(patrol_target, patrol_speed, delta)
				if global_position.distance_to(patrol_target) < 1.2:
					_pick_new_patrol_target()

		State.CHASE:
			if alert_label:
				alert_label.visible = true
			if player_ref == null or dist_to_player > detect_radius * 1.45 or dist_from_home > leash_radius:
				state = State.RETURN
			else:
				_move_toward_point(player_ref.global_position, chase_speed, delta)

		State.RETURN:
			if alert_label:
				alert_label.visible = false
			_move_toward_point(home_position, patrol_speed * 1.6, delta)
			if dist_from_home < 1.5:
				state = State.PATROL
				_pick_new_patrol_target()

		State.COOLDOWN:
			if alert_label:
				alert_label.visible = false
			cooldown_timer -= delta
			velocity.x = 0.0
			velocity.z = 0.0
			if cooldown_timer <= 0.0:
				state = State.RETURN

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	move_and_slide()
	_animate_dog(delta)


func _move_toward_point(target: Vector3, spd: float, delta: float) -> void:
	var dir := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	if dir.length_squared() > 0.04:
		dir = dir.normalized()
		velocity.x = dir.x * spd
		velocity.z = dir.z * spd
		var target_angle := atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, target_angle, 10.0 * delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0


func _pick_new_patrol_target() -> void:
	var ang := randf() * TAU
	var r := randf_range(2.0, patrol_radius)
	patrol_target = home_position + Vector3(cos(ang) * r, 0.0, sin(ang) * r)


func _animate_dog(delta: float) -> void:
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var freq := 16.0 if state == State.CHASE else 8.0
	if horiz_speed > 0.4:
		anim_time += delta * freq
		var swing := sin(anim_time) * 0.55
		if leg_fl: leg_fl.rotation.x = swing
		if leg_br: leg_br.rotation.x = swing
		if leg_fr: leg_fr.rotation.x = -swing
		if leg_bl: leg_bl.rotation.x = -swing
	else:
		for leg in [leg_fl, leg_fr, leg_bl, leg_br]:
			if leg:
				leg.rotation.x = lerpf(leg.rotation.x, 0.0, 10.0 * delta)

	if tail_pivot:
		tail_pivot.rotation.z = sin(Time.get_ticks_msec() * 0.015) * 0.4


func _on_bite_area_entered(body: Node3D) -> void:
	if state == State.COOLDOWN:
		return
	if body.is_in_group("player") and body.has_method("apply_hit"):
		var kb := body.global_position - global_position
		if kb.length_squared() < 0.01:
			kb = Vector3.FORWARD
		body.apply_hit(kb, "dog")
		_play_bark_sfx()
		state = State.COOLDOWN
		cooldown_timer = 2.5


func _play_bark_sfx() -> void:
	if AudioManager.is_muted:
		return
	if bark_audio_3d:
		bark_audio_3d.play()
	else:
		AudioManager.play_sfx("dog_bark")
