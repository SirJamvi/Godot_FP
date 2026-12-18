extends Node

var bgm_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_streams: Dictionary = {}
var is_muted: bool = false

const SFX_FILES := {
	"button_click": "res://assets/audio/sfx_button_click.wav",
	"pickup_ice": "res://assets/audio/sfx_pickup_ice.wav",
	"deliver_success": "res://assets/audio/sfx_deliver_success.wav",
	"crash": "res://assets/audio/sfx_crash.wav",
	"dog_bark": "res://assets/audio/sfx_dog_bark.wav",
	"ice_melt_fail": "res://assets/audio/sfx_ice_melt_fail.wav",
	"gameover": "res://assets/audio/sfx_gameover.wav",
	"boss_angry": "res://assets/audio/sfx_boss_angry.wav"
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	bgm_player = AudioStreamPlayer.new()
	bgm_player.bus = &"Master"
	bgm_player.volume_db = -10.0
	var bgm_stream := load("res://assets/audio/bgm_main.wav")
	if bgm_stream is AudioStreamWAV:
		bgm_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		bgm_stream.loop_begin = 0
		bgm_stream.loop_end = int(bgm_stream.get_length() * bgm_stream.mix_rate)
	bgm_player.stream = bgm_stream
	add_child(bgm_player)

	for key in SFX_FILES.keys():
		var stream = load(SFX_FILES[key])
		if stream:
			sfx_streams[key] = stream

	for i in range(6):
		var player := AudioStreamPlayer.new()
		player.bus = &"Master"
		player.volume_db = -4.0
		add_child(player)
		sfx_players.append(player)


func play_bgm() -> void:
	if is_muted or bgm_player == null or bgm_player.stream == null:
		return
	if not bgm_player.playing:
		bgm_player.play()


func stop_bgm() -> void:
	if bgm_player and bgm_player.playing:
		bgm_player.stop()


func toggle_mute() -> bool:
	is_muted = not is_muted
	AudioServer.set_bus_mute(0, is_muted)
	if not is_muted and not bgm_player.playing:
		bgm_player.play()
	return is_muted


func play_sfx(sfx_name: String) -> void:
	if is_muted or not sfx_streams.has(sfx_name):
		return
	for p in sfx_players:
		if not p.playing:
			p.stream = sfx_streams[sfx_name]
			p.play()
			return
	sfx_players[0].stream = sfx_streams[sfx_name]
	sfx_players[0].play()
