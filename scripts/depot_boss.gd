extends Node3D

enum BossState { CALM, WAITING_ANGRY, SCOLDING }

const CALM_SKIN := Color(0.95, 0.78, 0.65, 1.0)
const ANGRY_RED := Color(0.98, 0.10, 0.08, 1.0)
const SCOLD_LINES: Array[String] = [
	"WOY!! PELANGGAN DIREBUT RIVAL?! CEPATAN ANTAR ES-NYA!!",
	"ADUH! KOMPETITOR MENANG LAGI! PAKE NOS DONG!!",
	"KEPALA BOS SAMPAI GEDE & MERAH NIH! JANGAN KALAH LAGI!!"
]

var state: BossState = BossState.CALM
var scold_timer: float = 0.0
var anim_time: float = 0.0
var line_index: int = 0
var head_mat: StandardMaterial3D

@onready var body_root: Node3D = $BodyRoot
@onready var head_pivot: Node3D = $BodyRoot/HeadPivot
@onready var head_mesh: MeshInstance3D = $BodyRoot/HeadPivot/HeadMesh
@onready var brows_angry: Node3D = $BodyRoot/HeadPivot/BrowsAngry
@onready var mouth_shout: MeshInstance3D = $BodyRoot/HeadPivot/MouthShout
@onready var arm_l: Node3D = $BodyRoot/ArmL
@onready var arm_r: Node3D = $BodyRoot/ArmR
@onready var steam_particles: GPUParticles3D = $BodyRoot/HeadPivot/SteamParticles
@onready var speech_label: Label3D = $SpeechLabel
@onready var boss_audio_3d: AudioStreamPlayer3D = $BossAudio3D


func _ready() -> void:
	if head_mesh and head_mesh.mesh:
		var base_mat := head_mesh.get_active_material(0)
		if base_mat is StandardMaterial3D:
			head_mat = base_mat.duplicate() as StandardMaterial3D
		else:
			head_mat = StandardMaterial3D.new()
		head_mat.albedo_color = CALM_SKIN
		head_mesh.material_override = head_mat
	reset_calm()


func reset_calm() -> void:
	state = BossState.CALM
	scold_timer = 0.0
	if head_pivot:
		head_pivot.scale = Vector3.ONE
	if body_root:
		body_root.position.y = 0.0
	if arm_l:
		arm_l.rotation = Vector3.ZERO
	if arm_r:
		arm_r.rotation = Vector3.ZERO
	if brows_angry:
		brows_angry.visible = false
	if mouth_shout:
		mouth_shout.visible = false
	if steam_particles:
		steam_particles.emitting = false
	if head_mat:
		head_mat.albedo_color = CALM_SKIN
		head_mat.emission_enabled = false
	if speech_label:
		speech_label.text = "BOS ADIN CRYSTAL"
		speech_label.modulate = Color(0.75, 0.94, 1.0, 1.0)
		speech_label.font_size = 38


func set_waiting_angry(stolen_count: int) -> void:
	if state == BossState.SCOLDING:
		return
	state = BossState.WAITING_ANGRY
	if brows_angry:
		brows_angry.visible = true
	if speech_label:
		speech_label.text = "BOS: Awas balik ke Depot! (%d direbut!)" % stolen_count
		speech_label.modulate = Color(1.0, 0.45, 0.25, 1.0)
		speech_label.font_size = 44


func trigger_scold(stolen_count: int, player_node: Node3D) -> String:
	state = BossState.SCOLDING
	scold_timer = 5.2

	var msg: String
	if stolen_count > 1:
		msg = "WOY!! %d PELANGGAN DIREBUT RIVAL! KEPALA BOS SAMPAI MERAH NIH!!" % stolen_count
	else:
		msg = SCOLD_LINES[line_index % SCOLD_LINES.size()]
		line_index += 1

	if player_node and is_instance_valid(player_node):
		var dir := Vector3(player_node.global_position.x - global_position.x, 0.0, player_node.global_position.z - global_position.z)
		if dir.length_squared() > 0.05:
			rotation.y = atan2(-dir.x, -dir.z)

	if brows_angry:
		brows_angry.visible = true
	if mouth_shout:
		mouth_shout.visible = true
	if steam_particles:
		steam_particles.emitting = true
	if speech_label:
		speech_label.text = msg
		speech_label.modulate = Color(1.0, 0.22, 0.2, 1.0)
		speech_label.font_size = 48

	if not AudioManager.is_muted:
		if boss_audio_3d:
			boss_audio_3d.play()
		AudioManager.play_sfx("boss_angry")

	return msg


func _process(delta: float) -> void:
	anim_time += delta
	match state:
		BossState.CALM:
			if head_pivot:
				head_pivot.scale = head_pivot.scale.lerp(Vector3.ONE, 6.0 * delta)
			if head_mat:
				head_mat.albedo_color = head_mat.albedo_color.lerp(CALM_SKIN, 5.0 * delta)
				head_mat.emission_enabled = false
			if body_root:
				body_root.position.y = lerpf(body_root.position.y, 0.0, 8.0 * delta)
			if arm_l:
				arm_l.rotation.x = lerpf(arm_l.rotation.x, 0.0, 8.0 * delta)
			if arm_r:
				arm_r.rotation.x = lerpf(arm_r.rotation.x, 0.0, 8.0 * delta)

		BossState.WAITING_ANGRY:
			if head_pivot:
				var wait_scale := Vector3.ONE * (1.35 + sin(anim_time * 6.0) * 0.05)
				head_pivot.scale = head_pivot.scale.lerp(wait_scale, 7.0 * delta)
			if head_mat:
				head_mat.albedo_color = head_mat.albedo_color.lerp(Color(0.98, 0.42, 0.35), 5.0 * delta)
				head_mat.emission_enabled = true
				head_mat.emission = Color(0.35, 0.04, 0.03)
			if arm_l:
				arm_l.rotation.x = sin(anim_time * 5.0) * 0.35 - 0.3
			if arm_r:
				arm_r.rotation.x = -sin(anim_time * 5.0) * 0.35 - 0.3

		BossState.SCOLDING:
			scold_timer -= delta
			var pulse := 2.65 + sin(anim_time * 22.0) * 0.16
			if head_pivot:
				head_pivot.scale = head_pivot.scale.lerp(Vector3.ONE * pulse, 12.0 * delta)
				head_pivot.rotation.z = sin(anim_time * 26.0) * 0.14
			if head_mat:
				head_mat.albedo_color = head_mat.albedo_color.lerp(ANGRY_RED, 10.0 * delta)
				head_mat.emission_enabled = true
				head_mat.emission = Color(0.72, 0.06, 0.04)
			if body_root:
				body_root.position.y = absf(sin(anim_time * 16.0)) * 0.24
			if arm_l:
				arm_l.rotation.x = -1.7 + sin(anim_time * 20.0) * 0.85
				arm_l.rotation.z = 0.35
			if arm_r:
				arm_r.rotation.x = -1.7 - sin(anim_time * 20.0) * 0.85
				arm_r.rotation.z = -0.35

			if scold_timer <= 0.0:
				if head_pivot:
					head_pivot.rotation.z = 0.0
				reset_calm()
