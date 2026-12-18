extends Control

const WORLD_MIN := -146.0
const WORLD_MAX := 146.0

var player_pos: Vector3 = Vector3.ZERO
var player_rot_y: float = 0.0
var route_pts: PackedVector3Array = PackedVector3Array()
var heading_to_depot: bool = false
var depot_pos: Vector3 = Vector3(0, 0, 86)
var houses: Array[Node3D] = []
var active_house: Node3D = null
var traffic_positions: Array[Vector3] = []
var dog_data: Array[Dictionary] = []
var rival_positions: Array[Vector3] = []


func set_map_data(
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
	player_pos = p_pos
	player_rot_y = p_rot_y
	route_pts = p_route
	heading_to_depot = p_is_depot
	depot_pos = p_depot_pos
	houses = p_houses
	active_house = p_active_house
	traffic_positions = p_traffic
	dog_data = p_dogs
	rival_positions = p_rivals
	queue_redraw()


func _world_to_map(pos: Vector3) -> Vector2:
	var nx := inverse_lerp(WORLD_MIN, WORLD_MAX, pos.x)
	var nz := inverse_lerp(WORLD_MIN, WORLD_MAX, pos.z)
	return Vector2(clampf(nx, 0.0, 1.0) * size.x, clampf(nz, 0.0, 1.0) * size.y)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.18, 0.13, 0.94))

	var grid_col := Color(1.0, 1.0, 1.0, 0.05)
	for g in range(1, 5):
		var t := float(g) / 5.0
		draw_line(Vector2(size.x * t, 0), Vector2(size.x * t, size.y), grid_col, 1.0)
		draw_line(Vector2(0, size.y * t), Vector2(size.x, size.y * t), grid_col, 1.0)

	var road_col := Color(0.24, 0.27, 0.31, 1.0)
	var alley_col := Color(0.35, 0.37, 0.4, 1.0)
	var road_w := maxf(5.0, size.x * (10.0 / (WORLD_MAX - WORLD_MIN)))
	var alley_w := maxf(3.5, size.x * (7.0 / (WORLD_MAX - WORLD_MIN)))

	# Outer Ring Roads
	draw_line(_world_to_map(Vector3(-100, 0, 60)), _world_to_map(Vector3(100, 0, 60)), road_col, road_w)
	draw_line(_world_to_map(Vector3(-100, 0, -100)), _world_to_map(Vector3(100, 0, -100)), road_col, road_w)
	draw_line(_world_to_map(Vector3(-100, 0, 60)), _world_to_map(Vector3(-100, 0, -100)), road_col, road_w)
	draw_line(_world_to_map(Vector3(100, 0, 60)), _world_to_map(Vector3(100, 0, -100)), road_col, road_w)

	# Inner Ring Roads
	draw_line(_world_to_map(Vector3(-100, 0, 20)), _world_to_map(Vector3(100, 0, 20)), road_col, road_w)
	draw_line(_world_to_map(Vector3(-100, 0, -50)), _world_to_map(Vector3(100, 0, -50)), road_col, road_w)
	draw_line(_world_to_map(Vector3(-50, 0, 60)), _world_to_map(Vector3(-50, 0, -100)), road_col, road_w)
	draw_line(_world_to_map(Vector3(50, 0, 60)), _world_to_map(Vector3(50, 0, -100)), road_col, road_w)

	# Cross Avenue & Central Spine + Depot Alley
	draw_line(_world_to_map(Vector3(-112, 0, -18)), _world_to_map(Vector3(112, 0, -18)), alley_col, alley_w)
	draw_line(_world_to_map(Vector3(0, 0, -112)), _world_to_map(Vector3(0, 0, 88)), alley_col, alley_w)
	draw_line(_world_to_map(Vector3(-36, 0, -50)), _world_to_map(Vector3(-36, 0, -66)), alley_col, alley_w * 0.7)
	draw_line(_world_to_map(Vector3(36, 0, -50)), _world_to_map(Vector3(36, 0, -66)), alley_col, alley_w * 0.7)
	draw_line(_world_to_map(Vector3(-82, 0, -100)), _world_to_map(Vector3(-82, 0, -112)), alley_col, alley_w * 0.7)
	draw_line(_world_to_map(Vector3(82, 0, -100)), _world_to_map(Vector3(82, 0, -112)), alley_col, alley_w * 0.7)

	# GTA GPS Route Line
	if route_pts.size() >= 2:
		var mapped := PackedVector2Array()
		for p in route_pts:
			mapped.append(_world_to_map(p))
		var outer_col := Color(0.15, 0.85, 1.0, 0.45) if heading_to_depot else Color(1.0, 0.85, 0.12, 0.45)
		var inner_col := Color(0.65, 0.98, 1.0, 1.0) if heading_to_depot else Color(1.0, 0.96, 0.45, 1.0)
		draw_polyline(mapped, outer_col, 6.0, true)
		draw_polyline(mapped, inner_col, 2.8, true)

	# Depot marker (Cyan diamond)
	var dp := _world_to_map(depot_pos)
	var d_pts := PackedVector2Array([
		dp + Vector2(0, -6),
		dp + Vector2(6, 0),
		dp + Vector2(0, 6),
		dp + Vector2(-6, 0)
	])
	draw_colored_polygon(d_pts, Color(0.2, 0.9, 1.0, 1.0))

	# Houses
	for h in houses:
		if not is_instance_valid(h):
			continue
		var hp := _world_to_map(h.global_position)
		if h == active_house:
			draw_circle(hp, 7.0, Color(0.2, 1.0, 0.45, 0.45))
			draw_circle(hp, 4.2, Color(1.0, 0.92, 0.2, 1.0))
		else:
			draw_rect(Rect2(hp - Vector2(2.0, 2.0), Vector2(4, 4)), Color(0.85, 0.88, 0.92, 0.75))

	# Traffic vehicles
	for tp in traffic_positions:
		var mp := _world_to_map(tp)
		draw_circle(mp, 2.4, Color(1.0, 0.55, 0.18, 0.95))

	# Guard dogs
	for d in dog_data:
		var mp := _world_to_map(d.get("pos", Vector3.ZERO))
		var chasing: bool = d.get("chasing", false)
		if chasing:
			draw_circle(mp, 5.5, Color(1.0, 0.15, 0.15, 0.45))
		draw_circle(mp, 2.8, Color(1.0, 0.2, 0.25, 1.0))

	# Rival Couriers (Magenta pulsing diamonds)
	for rp in rival_positions:
		var mp := _world_to_map(rp)
		draw_circle(mp, 6.0, Color(0.95, 0.2, 0.95, 0.35))
		var r_pts := PackedVector2Array([
			mp + Vector2(0, -4.5),
			mp + Vector2(4.5, 0),
			mp + Vector2(0, 4.5),
			mp + Vector2(-4.5, 0)
		])
		draw_colored_polygon(r_pts, Color(1.0, 0.25, 0.9, 1.0))

	# Player directional triangle
	var pp := _world_to_map(player_pos)
	var fwd := Vector2(-sin(player_rot_y), -cos(player_rot_y)).normalized()
	var right := Vector2(-fwd.y, fwd.x)
	var tri := PackedVector2Array([
		pp + fwd * 7.0,
		pp - fwd * 4.2 + right * 4.4,
		pp - fwd * 4.2 - right * 4.4
	])
	draw_colored_polygon(tri, Color(1.0, 1.0, 1.0, 1.0))

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.35, 0.85, 1.0, 0.85), false, 2.0)
