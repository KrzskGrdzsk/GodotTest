@tool
extends StaticBody2D

@export var wall_polygon := PackedVector2Array([
	Vector2(-64.0, -32.0),
	Vector2(64.0, -32.0),
	Vector2(64.0, 32.0),
	Vector2(-64.0, 32.0)
]):
	set(value):
		wall_polygon = value
		_update_geometry()

@export var wall_color := Color(0.2, 0.22, 0.24, 1.0):
	set(value):
		wall_color = value
		_update_geometry()

var collision_polygon: CollisionPolygon2D
var polygon: Polygon2D


func _ready() -> void:
	_ensure_nodes()
	_update_geometry()


func get_world_polygon() -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in wall_polygon:
		result.append(to_global(point))
	return result


func get_world_rect() -> Rect2:
	var world_polygon := get_world_polygon()
	if world_polygon.is_empty():
		return Rect2(global_position, Vector2.ZERO)

	var rect := Rect2(world_polygon[0], Vector2.ZERO)
	for point in world_polygon:
		rect = rect.expand(point)
	return rect


func _update_geometry() -> void:
	_ensure_nodes()
	if collision_polygon == null or polygon == null:
		return

	collision_polygon.polygon = wall_polygon
	polygon.polygon = wall_polygon
	polygon.color = wall_color


func _ensure_nodes() -> void:
	if collision_polygon == null:
		collision_polygon = get_node_or_null("CollisionPolygon2D") as CollisionPolygon2D
	if polygon == null:
		polygon = get_node_or_null("Polygon2D") as Polygon2D

	if collision_polygon == null:
		var old_collision_shape := get_node_or_null("CollisionShape2D")
		if old_collision_shape != null:
			old_collision_shape.queue_free()

		collision_polygon = CollisionPolygon2D.new()
		collision_polygon.name = "CollisionPolygon2D"
		add_child(collision_polygon)
		if Engine.is_editor_hint():
			collision_polygon.owner = get_tree().edited_scene_root

	if polygon == null:
		polygon = Polygon2D.new()
		polygon.name = "Polygon2D"
		add_child(polygon)
		if Engine.is_editor_hint():
			polygon.owner = get_tree().edited_scene_root
