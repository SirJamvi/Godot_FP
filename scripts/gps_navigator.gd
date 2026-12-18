extends Node3D

var astar := AStar3D.new()
var route_mesh_instance: MeshInstance3D
var route_imm: ImmediateMesh
var ribbon_mat: StandardMaterial3D
var core_mat: StandardMaterial3D
var current_path: PackedVector3Array = PackedVector3Array()
var pulse_time: float = 0.0

# Expanded 300x300 Town Road & Alley Graph matching MainWorld.tscn
const ROAD_NODES: Array[Vector3] = [
	# 0..4: Outer South Road (z = 60)
	Vector3(-100, 0, 60),
	Vector3(-50, 0, 60),
	Vector3(-42, 0, 60),
	Vector3(0, 0, 60),
	Vector3(50, 0, 60),
	Vector3(100, 0, 60),      # 5

	# 6..12: Inner South Road (z = 20)
	Vector3(-100, 0, 20),     # 6
	Vector3(-50, 0, 20),      # 7
	Vector3(-24, 0, 20),      # 8
	Vector3(0, 0, 20),        # 9
	Vector3(24, 0, 20),       # 10
	Vector3(50, 0, 20),       # 11
	Vector3(100, 0, 20),      # 12

	# 13..17: Cross Avenue (z = -18)
	Vector3(-100, 0, -18),    # 13
	Vector3(-50, 0, -18),     # 14
	Vector3(0, 0, -18),       # 15
	Vector3(50, 0, -18),      # 16
	Vector3(100, 0, -18),     # 17

	# 18..26: Inner North Road (z = -50)
	Vector3(-100, 0, -50),    # 18
	Vector3(-50, 0, -50),     # 19
	Vector3(-36, 0, -50),     # 20
	Vector3(-22, 0, -50),     # 21
	Vector3(0, 0, -50),       # 22
	Vector3(22, 0, -50),      # 23
	Vector3(36, 0, -50),      # 24
	Vector3(50, 0, -50),      # 25
	Vector3(100, 0, -50),     # 26

	# 27..33: Outer North Road (z = -100)
	Vector3(-100, 0, -100),   # 27
	Vector3(-82, 0, -100),    # 28
	Vector3(-50, 0, -100),    # 29
	Vector3(0, 0, -100),      # 30
	Vector3(50, 0, -100),     # 31
	Vector3(82, 0, -100),     # 32
	Vector3(100, 0, -100),    # 33

	# 34..35: Depot Alley (x = 0)
	Vector3(0, 0, 74),        # 34
	Vector3(0, 0, 86),        # 35: DepotZone

	# 36..49: 14 Customer House Drop Zones
	Vector3(-24, 0, 12.2),    # 36: Warung Bu Sari
	Vector3(24, 0, 12.2),     # 37: Kedai Es Teh
	Vector3(-21.8, 0, -18),   # 38: Rumah Pak Budi
	Vector3(21.8, 0, -18),    # 39: Bakso Mas Joko
	Vector3(-22, 0, -40.2),   # 40: Rumah Pak RT
	Vector3(22, 0, -40.2),    # 41: Minimarket Segar
	Vector3(-36, 0, -65.8),   # 42: Kafe Pojok Utara
	Vector3(36, 0, -65.8),    # 43: Resto Bahari
	Vector3(-42, 0, 67.8),    # 44: Depot Bakmi Selatan
	Vector3(-111.8, 0, -18),  # 45: Pasar Barat
	Vector3(111.8, 0, -18),   # 46: Klinik Timur
	Vector3(-82, 0, -111.8),  # 47: Hotel Cendana Barat
	Vector3(0, 0, -111.8),    # 48: Pujasera Utara
	Vector3(82, 0, -111.8)    # 49: Mall Timur Raya
]

const ROAD_EDGES: Array[Array] = [
	# Outer South Road
	[0, 1], [1, 2], [2, 3], [3, 4], [4, 5],
	# Inner South Road
	[6, 7], [7, 8], [8, 9], [9, 10], [10, 11], [11, 12],
	# Cross Avenue
	[13, 14], [14, 15], [15, 16], [16, 17],
	# Inner North Road
	[18, 19], [19, 20], [20, 21], [21, 22], [22, 23], [23, 24], [24, 25], [25, 26],
	# Outer North Road
	[27, 28], [28, 29], [29, 30], [30, 31], [31, 32], [32, 33],
	# Vertical Corridors
	[0, 6], [6, 13], [13, 18], [18, 27],       # x = -100
	[1, 7], [7, 14], [14, 19], [19, 29],       # x = -50
	[34, 35], [3, 34], [9, 3], [9, 15], [15, 22], [22, 30], # x = 0 Spine + Depot
	[4, 11], [11, 16], [16, 25], [25, 31],     # x = 50
	[5, 12], [12, 17], [17, 26], [26, 33],     # x = 100
	# 14 House Drop-Zone Branches
	[8, 36],
	[10, 37],
	[15, 38],
	[15, 39],
	[21, 40],
	[23, 41],
	[20, 42],
	[24, 43],
	[2, 44],
	[13, 45],
	[17, 46],
	[28, 47],
	[30, 48],
	[32, 49]
]


func _ready() -> void:
	for i in range(ROAD_NODES.size()):
		astar.add_point(i, ROAD_NODES[i])
	for edge in ROAD_EDGES:
		astar.connect_points(edge[0], edge[1], true)

	route_imm = ImmediateMesh.new()
	route_mesh_instance = MeshInstance3D.new()
	route_mesh_instance.name = "RouteRibbon"
	route_mesh_instance.mesh = route_imm
	route_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(route_mesh_instance)

	ribbon_mat = StandardMaterial3D.new()
	ribbon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ribbon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ribbon_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ribbon_mat.albedo_color = Color(1.0, 0.88, 0.15, 0.65)

	core_mat = StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	core_mat.albedo_color = Color(1.0, 0.98, 0.65, 0.95)


func _process(delta: float) -> void:
	pulse_time += delta
	if ribbon_mat:
		var a := 0.52 + sin(pulse_time * 5.0) * 0.18
		ribbon_mat.albedo_color.a = a


func get_road_path(from_pos: Vector3, to_pos: Vector3) -> PackedVector3Array:
	var flat_from := Vector3(from_pos.x, 0.0, from_pos.z)
	var flat_to := Vector3(to_pos.x, 0.0, to_pos.z)

	var start_id := astar.get_closest_point(flat_from)
	var end_id := astar.get_closest_point(flat_to)
	var graph_path: PackedVector3Array = astar.get_point_path(start_id, end_id)

	var pts: Array[Vector3] = [flat_from]
	for p in graph_path:
		pts.append(Vector3(p.x, 0.0, p.z))
	pts.append(flat_to)

	if pts.size() >= 3:
		var v0 := pts[1] - pts[0]
		var v1 := pts[2] - pts[1]
		if v0.length_squared() > 0.1 and v1.length_squared() > 0.1:
			if v0.normalized().dot(v1.normalized()) < -0.2:
				pts.remove_at(1)

	if pts.size() >= 3:
		var n := pts.size()
		var vn1 := pts[n - 1] - pts[n - 2]
		var vn2 := pts[n - 2] - pts[n - 3]
		if vn1.length_squared() > 0.1 and vn2.length_squared() > 0.1:
			if vn1.normalized().dot(vn2.normalized()) < -0.2:
				pts.remove_at(n - 2)

	var clean: PackedVector3Array = PackedVector3Array()
	for p in pts:
		if clean.is_empty() or clean[clean.size() - 1].distance_to(p) > 0.6:
			clean.append(p)
	return clean


func update_route(from_pos: Vector3, to_pos: Vector3, is_depot: bool) -> PackedVector3Array:
	var clean := get_road_path(from_pos, to_pos)
	current_path = clean
	_rebuild_ribbon(clean, is_depot)
	return current_path


func _rebuild_ribbon(pts: PackedVector3Array, is_depot: bool) -> void:
	route_imm.clear_surfaces()
	if pts.size() < 2:
		return

	if is_depot:
		ribbon_mat.albedo_color = Color(0.18, 0.85, 1.0, ribbon_mat.albedo_color.a)
		core_mat.albedo_color = Color(0.75, 0.98, 1.0, 0.95)
	else:
		ribbon_mat.albedo_color = Color(1.0, 0.85, 0.12, ribbon_mat.albedo_color.a)
		core_mat.albedo_color = Color(1.0, 0.98, 0.65, 0.95)

	_add_strip_surface(pts, 0.68, 0.14, ribbon_mat)
	_add_strip_surface(pts, 0.26, 0.16, core_mat)


func _add_strip_surface(pts: PackedVector3Array, half_w: float, y_pos: float, mat: Material) -> void:
	var has_verts := false
	route_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLES, mat)
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var seg := Vector3(b.x - a.x, 0.0, b.z - a.z)
		if seg.length_squared() < 0.01:
			continue
		var dir := seg.normalized()
		var side := Vector3(-dir.z, 0.0, dir.x) * half_w

		var a_l := Vector3(a.x - side.x, y_pos, a.z - side.z)
		var a_r := Vector3(a.x + side.x, y_pos, a.z + side.z)
		var b_l := Vector3(b.x - side.x, y_pos, b.z - side.z)
		var b_r := Vector3(b.x + side.x, y_pos, b.z + side.z)

		route_imm.surface_add_vertex(a_l)
		route_imm.surface_add_vertex(b_l)
		route_imm.surface_add_vertex(b_r)

		route_imm.surface_add_vertex(a_l)
		route_imm.surface_add_vertex(b_r)
		route_imm.surface_add_vertex(a_r)
		has_verts = true

		if i < pts.size() - 2:
			var c := pts[i + 2]
			var seg_next := Vector3(c.x - b.x, 0.0, c.z - b.z)
			if seg_next.length_squared() >= 0.01:
				var next_dir := seg_next.normalized()
				var next_side := Vector3(-next_dir.z, 0.0, next_dir.x) * half_w
				var nb_l := Vector3(b.x - next_side.x, y_pos, b.z - next_side.z)
				var nb_r := Vector3(b.x + next_side.x, y_pos, b.z + next_side.z)
				var center_b := Vector3(b.x, y_pos, b.z)
				route_imm.surface_add_vertex(center_b)
				route_imm.surface_add_vertex(b_l)
				route_imm.surface_add_vertex(nb_l)

				route_imm.surface_add_vertex(center_b)
				route_imm.surface_add_vertex(b_r)
				route_imm.surface_add_vertex(nb_r)

	if not has_verts:
		route_imm.surface_add_vertex(Vector3.ZERO)
		route_imm.surface_add_vertex(Vector3(0.01, 0, 0))
		route_imm.surface_add_vertex(Vector3(0, 0, 0.01))
	route_imm.surface_end()
