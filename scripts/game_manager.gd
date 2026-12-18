extends Node

const SAVE_PATH := "user://highscore.save"

@export var round_duration: float = 180.0
@export var max_lives: int = 5
@export var max_ice: int = 3
@export var base_melt_rate: float = 2.8

var time_left: float = 180.0
var score: int = 0
var high_score: int = 0
var lives: int = 5
var deliveries_done: int = 0
var ice_count: int = 3
var ice_freshness: float = 100.0
var is_game_over: bool = false

var houses: Array[Node3D] = []
var active_house: Node3D = null
var last_house: Node3D = null
var order_start_distance: float = 40.0

var player: Node3D
var depot_zone: Area3D
var hud: CanvasLayer
var gps_navigator: Node3D
var traffic_nodes: Array[Node3D] = []
var dog_nodes: Array[Node3D] = []
var rival_couriers: Array[Node3D] = []
var depot_boss: Node3D
var pending_stolen_scolds: int = 0

var start_pos: Vector3
var start_rot_y: float = 0.0


func _ready() -> void:
	high_score = _load_high_score()
	player = get_tree().get_first_node_in_group("player")
	depot_zone = get_node_or_null("../DepotEs/DepotZone")
	depot_boss = get_node_or_null("../DepotEs/DepotBoss")
	hud = get_node_or_null("../HUD")
	gps_navigator = get_node_or_null("../GPSNavigator")

	var outer_hw := get_node_or_null("../TrafficSystem/OuterHighwayCW")
	if outer_hw:
		for c in outer_hw.get_children():
			if c is Node3D:
				traffic_nodes.append(c)
	var outer_loop := get_node_or_null("../TrafficSystem/OuterLoopCW")
	if outer_loop:
		for c in outer_loop.get_children():
			if c is Node3D:
				traffic_nodes.append(c)
	var inner_loop := get_node_or_null("../TrafficSystem/InnerLoopCCW")
	if inner_loop:
		for c in inner_loop.get_children():
			if c is Node3D:
				traffic_nodes.append(c)
	var dogs_root := get_node_or_null("../GuardDogs")
	if dogs_root:
		for d in dogs_root.get_children():
			if d is Node3D:
				dog_nodes.append(d)
	var rivals_root := get_node_or_null("../RivalCouriers")
	if rivals_root:
		for r in rivals_root.get_children():
			if r is Node3D:
				rival_couriers.append(r)
				if r.has_signal("order_stolen"):
					r.order_stolen.connect(_on_order_stolen)

	for node in get_tree().get_nodes_in_group("delivery_houses"):
		if node is Node3D:
			houses.append(node)
			if node.has_signal("order_delivered"):
				node.order_delivered.connect(_on_order_delivered)

	if player:
		start_pos = player.global_position
		start_rot_y = player.rotation.y
		if player.has_signal("player_hit"):
			player.player_hit.connect(_on_player_hit)

	if depot_zone and depot_zone.has_signal("player_entered_depot"):
		depot_zone.player_entered_depot.connect(_on_player_entered_depot)

	if hud:
		hud.restart_requested.connect(restart_game)
		hud.main_menu_requested.connect(_go_to_main_menu)

	AudioManager.play_bgm()
	start_new_round()


func start_new_round() -> void:
	get_tree().paused = false
	is_game_over = false
	time_left = round_duration
	score = 0
	lives = max_lives
	deliveries_done = 0
	ice_count = max_ice
	ice_freshness = 100.0
	pending_stolen_scolds = 0
	if depot_boss and depot_boss.has_method("reset_calm"):
		depot_boss.reset_calm()

	if player and player.has_method("reset_to_start"):
		player.reset_to_start(start_pos, start_rot_y)

	_assign_next_order()
	if hud:
		hud.hide_overlays()
		hud.show_toast("3 Karung Es Dimuat! Antar ke " + active_house.house_name + "!", Color(0.3, 0.9, 1.0))
	_sync_ui_and_visuals()


func restart_game() -> void:
	start_new_round()


func _process(delta: float) -> void:
	if is_game_over or get_tree().paused:
		return

	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_end_game("Waktu Habis!")
		return

	# Ice melts while carrying ice to customers
	if ice_count > 0 and active_house != null:
		ice_freshness -= base_melt_rate * delta
		if ice_freshness <= 0.0:
			_handle_ice_melted()

	_sync_ui_and_visuals()


func _sync_ui_and_visuals() -> void:
	var target_pos := Vector3.ZERO
	var heading_to_depot := false
	var target_label := "Depot Es Kristal (Titik A)"

	if ice_count > 0 and active_house != null:
		target_pos = active_house.get_drop_position()
		target_label = active_house.house_name
		heading_to_depot = false
	elif depot_zone != null:
		target_pos = depot_zone.global_position
		heading_to_depot = true

	var dist := 0.0
	var route := PackedVector3Array()
	if player:
		dist = player.global_position.distance_to(target_pos)
		if gps_navigator and gps_navigator.has_method("update_route"):
			route = gps_navigator.update_route(player.global_position, target_pos, heading_to_depot)
		if player.has_method("update_ice_visuals"):
			player.update_ice_visuals(ice_count, ice_freshness)
		if player.has_method("update_waypoint_arrow"):
			player.update_waypoint_arrow(target_pos, heading_to_depot)

	if hud:
		var speed_kmh := int(absf(player.current_speed) * 3.2) if player else 0
		hud.update_hud(
			score,
			time_left,
			lives,
			max_lives,
			ice_count,
			max_ice,
			ice_freshness,
			player.boost_stamina if player else 100.0,
			target_label,
			int(dist),
			heading_to_depot,
			deliveries_done,
			speed_kmh,
			player.is_offroad if player else false
		)
		if hud.has_method("update_minimap") and player:
			var t_pos: Array[Vector3] = []
			for t in traffic_nodes:
				if is_instance_valid(t):
					t_pos.append(t.global_position)
			var d_data: Array[Dictionary] = []
			for d in dog_nodes:
				if is_instance_valid(d):
					d_data.append({
						"pos": d.global_position,
						"chasing": d.get("state") == 1
					})
			var r_pos: Array[Vector3] = []
			for r in rival_couriers:
				if is_instance_valid(r):
					r_pos.append(r.global_position)
			hud.update_minimap(
				player.global_position,
				player.rotation.y,
				route,
				heading_to_depot,
				depot_zone.global_position if depot_zone else Vector3(0, 0, 86),
				houses,
				active_house,
				t_pos,
				d_data,
				r_pos
			)


func _assign_next_order() -> void:
	for h in houses:
		if h.has_method("set_order_active"):
			h.set_order_active(false)

	if houses.is_empty():
		active_house = null
		return

	var candidates: Array[Node3D] = []
	for h in houses:
		if h == last_house:
			continue
		var too_close_to_rival := false
		for r in rival_couriers:
			if is_instance_valid(r) and r.global_position.distance_to(h.get_drop_position()) < 38.0:
				too_close_to_rival = true
				break
		if not too_close_to_rival:
			candidates.append(h)
	if candidates.is_empty():
		for h in houses:
			if h != last_house:
				candidates.append(h)
	if candidates.is_empty():
		candidates = houses.duplicate()

	active_house = candidates[randi() % candidates.size()]
	last_house = active_house
	if active_house.has_method("set_order_active"):
		active_house.set_order_active(true)

	for r in rival_couriers:
		if is_instance_valid(r) and r.has_method("set_target"):
			r.set_target(active_house.get_drop_position(), active_house)

	if player:
		order_start_distance = player.global_position.distance_to(active_house.get_drop_position())
	else:
		order_start_distance = 40.0


func _on_order_delivered(house: Node3D) -> void:
	if is_game_over or house != active_house or ice_count <= 0:
		return

	var dist_bonus := int(order_start_distance * 1.2)
	var fresh_bonus := int(ice_freshness)
	var points := 100 + dist_bonus + fresh_bonus
	score += points
	deliveries_done += 1
	ice_count -= 1

	AudioManager.play_sfx("deliver_success")
	if hud:
		hud.show_toast("+%d PTS! (Jarak +%d | Es +%d)" % [points, dist_bonus, fresh_bonus], Color(0.35, 1.0, 0.55))

	if ice_count > 0:
		ice_freshness = 100.0
		_assign_next_order()
	else:
		if active_house.has_method("set_order_active"):
			active_house.set_order_active(false)
		active_house = null
		if hud:
			hud.show_toast("Es Habis! Kembali ke Depot Es (Titik A)!", Color(0.25, 0.85, 1.0))

	_sync_ui_and_visuals()


func _on_player_entered_depot() -> void:
	if is_game_over:
		return
	if pending_stolen_scolds > 0:
		if depot_boss and depot_boss.has_method("trigger_scold"):
			var scold_line: String = depot_boss.trigger_scold(pending_stolen_scolds, player)
			if hud and hud.has_method("show_boss_scold"):
				hud.show_boss_scold(scold_line)
		pending_stolen_scolds = 0
	if ice_count < max_ice:
		ice_count = max_ice
		ice_freshness = 100.0
		AudioManager.play_sfx("pickup_ice")
		if active_house == null:
			_assign_next_order()
		if hud:
			var house_label: String = str(active_house.house_name) if active_house else "Pelanggan"
			var msg: String = "Es Penuh (3/3)! Antar ke " + house_label
			hud.show_toast(msg, Color(0.3, 0.92, 1.0))
		_sync_ui_and_visuals()


func _handle_ice_melted() -> void:
	AudioManager.play_sfx("ice_melt_fail")
	ice_count -= 1
	if ice_count > 0:
		ice_freshness = 100.0
		if hud:
			hud.show_toast("1 Karung Es Mencair! Sisa %d karung" % ice_count, Color(1.0, 0.55, 0.2))
	else:
		if active_house and active_house.has_method("set_order_active"):
			active_house.set_order_active(false)
		active_house = null
		ice_freshness = 0.0
		if hud:
			hud.show_toast("Semua Es Mencair! Kembali ke Depot Es!", Color(1.0, 0.35, 0.35))


func _on_player_hit(source: String) -> void:
	if is_game_over:
		return
	lives -= 1
	ice_freshness = maxf(0.0, ice_freshness - 15.0)
	if hud and hud.has_method("flash_damage"):
		hud.flash_damage()
	if source == "traffic":
		AudioManager.play_sfx("crash")
		if hud:
			hud.show_toast("Tertabrak Lalu Lintas! -1 Nyawa", Color(1.0, 0.32, 0.32))
	elif source == "rival":
		AudioManager.play_sfx("crash")
		if hud:
			hud.show_toast("Diserempet Kurir Rival! -1 Nyawa", Color(1.0, 0.32, 0.85))
	else:
		AudioManager.play_sfx("dog_bark")
		if hud:
			hud.show_toast("Digigit Anjing Penjaga! -1 Nyawa", Color(1.0, 0.45, 0.25))

	if lives <= 0:
		_end_game("Motor Rusak! Nyawa Habis")
	elif ice_freshness <= 0.0 and ice_count > 0:
		_handle_ice_melted()

	_sync_ui_and_visuals()


func _on_order_stolen(_rival: Node3D, house: Node3D) -> void:
	if is_game_over or house != active_house:
		return
	score = maxi(0, score - 50)
	pending_stolen_scolds += 1
	if depot_boss and depot_boss.has_method("set_waiting_angry"):
		depot_boss.set_waiting_angry(pending_stolen_scolds)
	AudioManager.play_sfx("ice_melt_fail")
	if hud:
		hud.flash_damage()
		hud.show_toast("Pesanan %s Direbut Kurir Rival! (-50 PTS)" % house.house_name, Color(1.0, 0.3, 0.9))
	if ice_count > 0:
		_assign_next_order()
	_sync_ui_and_visuals()


func _end_game(reason: String) -> void:
	is_game_over = true
	if player:
		player.controls_enabled = false
	if score > high_score:
		high_score = score
		_save_high_score(high_score)
	AudioManager.play_sfx("gameover")
	if hud:
		hud.show_game_over(reason, score, deliveries_done, high_score)


func _go_to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")


func _load_high_score() -> int:
	if not FileAccess.file_exists(SAVE_PATH):
		return 0
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f:
		return int(f.get_32())
	return 0


func _save_high_score(val: int) -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_32(val)
