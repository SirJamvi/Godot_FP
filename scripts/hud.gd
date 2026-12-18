extends CanvasLayer

signal restart_requested
signal main_menu_requested

@onready var score_label: Label = $TopBar/HBox/ScoreLabel
@onready var deliveries_count_label: Label = $TopBar/HBox/DeliveriesCountLabel
@onready var timer_label: Label = $TopBar/HBox/TimerLabel
@onready var lives_label: Label = $TopBar/HBox/LivesLabel
@onready var pause_btn: Button = $TopBar/HBox/PauseBtn

@onready var mission_label: Label = $MissionBanner/MissionLabel
@onready var ice_stock_label: Label = $IcePanel/VBox/IceStockLabel
@onready var freshness_bar: ProgressBar = $IcePanel/VBox/FreshnessBar
@onready var freshness_label: Label = $IcePanel/VBox/FreshnessLabel
@onready var boost_bar: ProgressBar = $IcePanel/VBox/BoostBar
@onready var speed_label: Label = $IcePanel/VBox/SpeedLabel
@onready var minimap_canvas: Control = $MinimapPanel/VBox/MinimapCanvas
@onready var damage_flash: ColorRect = $DamageFlash
@onready var mute_btn: Button = $PauseOverlay/Panel/VBox/MuteBtn

@onready var toast_label: Label = $ToastLabel
@onready var boss_scold_banner: PanelContainer = $BossScoldBanner
@onready var boss_quote_label: Label = $BossScoldBanner/VBox/QuoteLabel
@onready var pause_overlay: ColorRect = $PauseOverlay
@onready var tutorial_overlay: ColorRect = $TutorialOverlay
@onready var gameover_overlay: ColorRect = $GameOverOverlay

@onready var go_reason_label: Label = $GameOverOverlay/Panel/VBox/ReasonLabel
@onready var go_score_label: Label = $GameOverOverlay/Panel/VBox/FinalScoreLabel
@onready var go_deliveries_label: Label = $GameOverOverlay/Panel/VBox/DeliveriesLabel
@onready var go_highscore_label: Label = $GameOverOverlay/Panel/VBox/HighScoreLabel

var toast_timer: float = 0.0
var boss_scold_timer: float = 0.0
var is_game_over_shown: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	toast_label.visible = false
	hide_overlays()

	pause_btn.pressed.connect(_on_pause_pressed)
	$PauseOverlay/Panel/VBox/ResumeBtn.pressed.connect(_on_resume_pressed)
	$PauseOverlay/Panel/VBox/TutorialBtn.pressed.connect(_on_tutorial_pressed)
	$PauseOverlay/Panel/VBox/MuteBtn.pressed.connect(_on_mute_pressed)
	$PauseOverlay/Panel/VBox/RestartBtn.pressed.connect(_on_restart_pressed)
	$PauseOverlay/Panel/VBox/MenuBtn.pressed.connect(_on_menu_pressed)
	$PauseOverlay/Panel/VBox/ExitBtn.pressed.connect(_on_exit_pressed)
	_update_mute_btn()

	$TutorialOverlay/Panel/VBox/CloseTutorialBtn.pressed.connect(_on_close_tutorial_pressed)

	$GameOverOverlay/Panel/VBox/PlayAgainBtn.pressed.connect(_on_restart_pressed)
	$GameOverOverlay/Panel/VBox/MenuBtn.pressed.connect(_on_menu_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if is_game_over_shown:
		return
	if event.is_action_pressed("pause"):
		if tutorial_overlay.visible:
			tutorial_overlay.visible = false
		elif pause_overlay.visible:
			_on_resume_pressed()
		else:
			_on_pause_pressed()


func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_label.visible = false
	if boss_scold_timer > 0.0:
		boss_scold_timer -= delta
		if boss_scold_banner:
			boss_scold_banner.position.y = 186.0 + sin(Time.get_ticks_msec() * 0.04) * 4.0
		if boss_scold_timer <= 0.0 and boss_scold_banner:
			boss_scold_banner.visible = false
	if damage_flash and damage_flash.color.a > 0.0:
		damage_flash.color.a = maxf(0.0, damage_flash.color.a - 1.8 * delta)


func flash_damage() -> void:
	if damage_flash:
		damage_flash.color.a = 0.45


func update_hud(
	score_val: int,
	time_left: float,
	lives: int,
	max_lives: int,
	ice_count: int,
	max_ice: int,
	freshness: float,
	boost_val: float,
	target_name: String,
	dist_m: int,
	to_depot: bool,
	deliveries_done: int = 0,
	speed_kmh: int = 0,
	is_offroad: bool = false
) -> void:
	score_label.text = "SKOR: %d" % score_val
	if deliveries_count_label:
		deliveries_count_label.text = "TERKIRIM: %d" % deliveries_done
	if speed_label:
		if is_offroad:
			speed_label.text = "Kecepatan: %d KM/H (LUMPUR!)" % speed_kmh
			speed_label.modulate = Color(0.95, 0.65, 0.25)
		else:
			speed_label.text = "Kecepatan: %d KM/H" % speed_kmh
			speed_label.modulate = Color(0.75, 0.94, 1.0)

	var secs := ceili(time_left)
	var mins := secs / 60
	var rem := secs % 60
	timer_label.text = "WAKTU: %02d:%02d" % [mins, rem]
	timer_label.modulate = Color(1.0, 0.35, 0.35) if secs <= 20 else Color.WHITE

	var hearts := ""
	for i in range(max_lives):
		hearts += "♥ " if i < lives else "♡ "
	lives_label.text = hearts.strip_edges()

	ice_stock_label.text = "Muatan Es: %d / %d Karung" % [ice_count, max_ice]
	freshness_bar.value = freshness
	freshness_label.text = "Kondisi Es: %d%%" % int(roundf(freshness))
	if freshness > 55.0:
		freshness_bar.modulate = Color(0.25, 0.85, 1.0)
		freshness_label.modulate = Color.WHITE
	elif freshness > 25.0:
		freshness_bar.modulate = Color(1.0, 0.8, 0.2)
		freshness_label.modulate = Color(1.0, 0.9, 0.4)
	else:
		freshness_bar.modulate = Color(1.0, 0.3, 0.25)
		var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.014)
		freshness_label.modulate = Color(1.0, 0.35, 0.35, pulse)

	boost_bar.value = boost_val

	if to_depot:
		mission_label.text = "KEMBALI KE: %s (%d m)" % [target_name, dist_m]
		mission_label.modulate = Color(0.35, 0.9, 1.0)
	else:
		mission_label.text = "ANTAR KE: %s (%d m)" % [target_name, dist_m]
		mission_label.modulate = Color(1.0, 0.92, 0.3)


func show_toast(msg: String, color: Color = Color.WHITE) -> void:
	toast_label.text = msg
	toast_label.modulate = color
	toast_label.visible = true
	toast_timer = 2.6


func show_boss_scold(quote: String) -> void:
	if boss_quote_label:
		boss_quote_label.text = quote
	if boss_scold_banner:
		boss_scold_banner.visible = true
	boss_scold_timer = 4.4


func update_minimap(
	p_pos: Vector3,
	p_rot_y: float,
	p_route: PackedVector3Array,
	p_is_depot: bool,
	p_depot_pos: Vector3,
	p_houses: Array[Node3D],
	p_active_house: Node3D,
	p_traffic: Array[Vector3],
	p_dogs: Array[Dictionary],
	p_rivals: Array[Vector3] = []
) -> void:
	if minimap_canvas and minimap_canvas.has_method("set_map_data"):
		minimap_canvas.set_map_data(
			p_pos,
			p_rot_y,
			p_route,
			p_is_depot,
			p_depot_pos,
			p_houses,
			p_active_house,
			p_traffic,
			p_dogs,
			p_rivals
		)


func hide_overlays() -> void:
	is_game_over_shown = false
	pause_overlay.visible = false
	tutorial_overlay.visible = false
	gameover_overlay.visible = false
	if boss_scold_banner:
		boss_scold_banner.visible = false
	boss_scold_timer = 0.0


func show_game_over(reason: String, final_score: int, deliveries: int, best_score: int) -> void:
	is_game_over_shown = true
	pause_overlay.visible = false
	tutorial_overlay.visible = false
	gameover_overlay.visible = true
	go_reason_label.text = reason
	go_score_label.text = "Total Skor: %d" % final_score
	go_deliveries_label.text = "Pesanan Terkirim: %d Rumah" % deliveries
	go_highscore_label.text = "Skor Tertinggi: %d" % best_score


func _on_pause_pressed() -> void:
	AudioManager.play_sfx("button_click")
	get_tree().paused = true
	pause_overlay.visible = true


func _on_resume_pressed() -> void:
	AudioManager.play_sfx("button_click")
	pause_overlay.visible = false
	tutorial_overlay.visible = false
	get_tree().paused = false


func _on_tutorial_pressed() -> void:
	AudioManager.play_sfx("button_click")
	tutorial_overlay.visible = true


func _on_close_tutorial_pressed() -> void:
	AudioManager.play_sfx("button_click")
	tutorial_overlay.visible = false


func _on_restart_pressed() -> void:
	AudioManager.play_sfx("button_click")
	hide_overlays()
	get_tree().paused = false
	restart_requested.emit()


func _on_menu_pressed() -> void:
	AudioManager.play_sfx("button_click")
	get_tree().paused = false
	main_menu_requested.emit()


func _on_exit_pressed() -> void:
	AudioManager.play_sfx("button_click")
	get_tree().quit()


func _on_mute_pressed() -> void:
	AudioManager.toggle_mute()
	AudioManager.play_sfx("button_click")
	_update_mute_btn()


func _update_mute_btn() -> void:
	if mute_btn:
		mute_btn.text = "SUARA: MATI" if AudioManager.is_muted else "SUARA: NYALA"
