extends RefCounted

var astar := AStarGrid2D.new()
var origin := Vector2.ZERO
var cell_size := 64.0
var world_size := Vector2.ZERO
var is_initialized := false
var wall_polygons: Array[PackedVector2Array] = []


func configure(new_origin: Vector2, new_world_size: Vector2, new_cell_size: float, walls_root: Node) -> void:
	origin = new_origin
	world_size = new_world_size
	cell_size = new_cell_size
	wall_polygons.clear()

	var grid_size := Vector2i(
		maxi(1, int(ceil(world_size.x / cell_size))),
		maxi(1, int(ceil(world_size.y / cell_size)))
	)

	astar = AStarGrid2D.new()
	astar.region = Rect2i(Vector2i.ZERO, grid_size)
	astar.cell_size = Vector2(cell_size, cell_size)
	astar.offset = origin + Vector2.ONE * (cell_size * 0.5)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()

	if walls_root != null:
		for child in walls_root.get_children():
			if child.has_method("get_world_polygon"):
				var wall_polygon: PackedVector2Array = child.get_world_polygon()
				wall_polygons.append(wall_polygon)
				_mark_world_polygon_solid(wall_polygon)
			elif child.has_method("get_world_rect"):
				_mark_world_rect_solid(child.get_world_rect())

	is_initialized = true


func get_step_towards(start_world: Vector2, desired_world: Vector2, max_distance: float) -> Vector2:
	if not is_initialized or max_distance <= 0.0:
		return start_world

	if _is_direct_path_clear(start_world, desired_world):
		return _move_along_segment(start_world, desired_world, max_distance)

	var start_cell := _find_nearest_walkable_cell(world_to_cell(start_world))
	var target_cell := _find_nearest_walkable_cell(world_to_cell(desired_world))
	if start_cell == Vector2i(-1, -1) or target_cell == Vector2i(-1, -1):
		return start_world

	var path: PackedVector2Array = astar.get_point_path(start_cell, target_cell)
	if path.is_empty():
		return start_world

	var path_points: Array[Vector2] = [start_world]
	for i in range(1, path.size()):
		path_points.append(path[i])

	var resolved_target := _resolve_target_world(desired_world, target_cell)
	if path_points.is_empty() or path_points[path_points.size() - 1].distance_to(resolved_target) > 0.001:
		path_points.append(resolved_target)

	path_points = _smooth_path(path_points)

	var current := start_world
	var remaining := max_distance
	for i in range(1, path_points.size()):
		var segment_target: Vector2 = path_points[i]
		var distance_to_segment: float = current.distance_to(segment_target)
		if distance_to_segment <= 0.001:
			current = segment_target
			continue

		if distance_to_segment <= remaining:
			current = segment_target
			remaining -= distance_to_segment
			continue

		return _move_along_segment(current, segment_target, remaining)

	return current


func world_to_cell(world_position: Vector2) -> Vector2i:
	return Vector2i(
		int(floor((world_position.x - origin.x) / cell_size)),
		int(floor((world_position.y - origin.y) / cell_size))
	)


func cell_to_world(cell: Vector2i) -> Vector2:
	return origin + Vector2(cell) * cell_size + Vector2.ONE * (cell_size * 0.5)


func _mark_world_rect_solid(world_rect: Rect2) -> void:
	var min_cell := world_to_cell(world_rect.position)
	var max_cell := world_to_cell(world_rect.position + world_rect.size)

	for y in range(min_cell.y, max_cell.y + 1):
		for x in range(min_cell.x, max_cell.x + 1):
			var cell := Vector2i(x, y)
			if _is_cell_in_region(cell):
				astar.set_point_solid(cell, true)


func _mark_world_polygon_solid(world_polygon: PackedVector2Array) -> void:
	if world_polygon.is_empty():
		return

	var bounds := Rect2(world_polygon[0], Vector2.ZERO)
	for point in world_polygon:
		bounds = bounds.expand(point)

	var min_cell := world_to_cell(bounds.position)
	var max_cell := world_to_cell(bounds.position + bounds.size)

	for y in range(min_cell.y, max_cell.y + 1):
		for x in range(min_cell.x, max_cell.x + 1):
			var cell := Vector2i(x, y)
			if not _is_cell_in_region(cell):
				continue

			var cell_center := cell_to_world(cell)
			if Geometry2D.is_point_in_polygon(cell_center, world_polygon):
				astar.set_point_solid(cell, true)


func _smooth_path(path_points: Array[Vector2]) -> Array[Vector2]:
	if path_points.size() <= 2:
		return path_points

	var smoothed: Array[Vector2] = [path_points[0]]
	var anchor_index := 0

	while anchor_index < path_points.size() - 1:
		var furthest_visible_index := anchor_index + 1
		for candidate_index in range(anchor_index + 2, path_points.size()):
			if _is_direct_path_clear(path_points[anchor_index], path_points[candidate_index]):
				furthest_visible_index = candidate_index
			else:
				break

		smoothed.append(path_points[furthest_visible_index])
		anchor_index = furthest_visible_index

	return smoothed


func _move_along_segment(start_world: Vector2, target_world: Vector2, max_distance: float) -> Vector2:
	var distance: float = start_world.distance_to(target_world)
	if distance <= max_distance:
		return target_world

	return start_world + (target_world - start_world).normalized() * max_distance


func _is_direct_path_clear(start_world: Vector2, target_world: Vector2) -> bool:
	if wall_polygons.is_empty():
		return true

	for wall_polygon in wall_polygons:
		if wall_polygon.is_empty():
			continue

		if Geometry2D.is_point_in_polygon(start_world, wall_polygon) or Geometry2D.is_point_in_polygon(target_world, wall_polygon):
			return false

		for i in range(wall_polygon.size()):
			var from_point := wall_polygon[i]
			var to_point := wall_polygon[(i + 1) % wall_polygon.size()]
			var intersection: Variant = Geometry2D.segment_intersects_segment(start_world, target_world, from_point, to_point)
			if intersection != null:
				return false

	return true


func _find_nearest_walkable_cell(start_cell: Vector2i) -> Vector2i:
	if _is_walkable(start_cell):
		return start_cell

	for radius in range(1, 6):
		for y in range(start_cell.y - radius, start_cell.y + radius + 1):
			for x in range(start_cell.x - radius, start_cell.x + radius + 1):
				var candidate := Vector2i(x, y)
				if _is_walkable(candidate):
					return candidate

	return Vector2i(-1, -1)


func _resolve_target_world(desired_world: Vector2, target_cell: Vector2i) -> Vector2:
	var desired_cell := world_to_cell(desired_world)
	if desired_cell == target_cell and _is_walkable(desired_cell):
		return desired_world

	return cell_to_world(target_cell)


func _is_walkable(cell: Vector2i) -> bool:
	return _is_cell_in_region(cell) and not astar.is_point_solid(cell)


func _is_cell_in_region(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < astar.region.size.x and cell.y < astar.region.size.y
