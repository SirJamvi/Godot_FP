extends Control

@onready var play_btn: Button = $CenterCard/VBox/PlayBtn
@onready var tutorial_btn: Button = $CenterCard/VBox/TutorialBtn
@onready var exit_btn: Button = $CenterCard/VBox/ExitBtn
@onready var mute_btn: Button = $CenterCard/VBox/MuteBtn
@onready var highscore_label: Label = $CenterCard/VBox/HighScoreLabel
@onready var tutorial_modal: ColorRect = $TutorialModal
@onready var close_tutorial_btn: Button = $TutorialModal/Panel/VBox/CloseBtn
@onready var camera_pivot: Node3D = $MenuBackdrop3D/CameraPivot


func _ready() -> void:
	get_tree().paused = false
	tutorial_modal.visible = false
	AudioManager.play_bgm()
	_refresh_highscore()

	play_btn.pressed.connect(_on_play_pressed)
	tutorial_btn.pressed.connect(_on_tutorial_pressed)
	exit_btn.pressed.connect(_on_exit_pressed)
	mute_btn.pressed.connect(_on_mute_pressed)
	close_tutorial_btn.pressed.connect(_on_close_tutorial_pressed)
	_update_mute_text()


func _process(delta: float) -> void:
	if camera_pivot:
		camera_pivot.rotate_y(0.18 * delta)


func _on_play_pressed() -> void:
	AudioManager.play_sfx("button_click")
	get_tree().change_scene_to_file("res://scenes/world/MainWorld.tscn")


func _on_tutorial_pressed() -> void:
	AudioManager.play_sfx("button_click")
	tutorial_modal.visible = true


func _on_close_tutorial_pressed() -> void:
	AudioManager.play_sfx("button_click")
	tutorial_modal.visible = false


func _on_exit_pressed() -> void:
	AudioManager.play_sfx("button_click")
	get_tree().quit()


func _on_mute_pressed() -> void:
	AudioManager.toggle_mute()
	AudioManager.play_sfx("button_click")
	_update_mute_text()


func _update_mute_text() -> void:
	mute_btn.text = "Suara: MATI" if AudioManager.is_muted else "Suara: NYALA"


func _refresh_highscore() -> void:
	var best := 0
	if FileAccess.file_exists("user://highscore.save"):
		var f := FileAccess.open("user://highscore.save", FileAccess.READ)
		if f:
			best = int(f.get_32())
	highscore_label.text = "Skor Tertinggi: %d" % best
