extends CharacterBody2D

signal turn_action_finished(enemy)

@export var movement_speed := 180.0
@export var move_distance_per_turn := 100.0
@export var catch_distance := 48.0

@onready var sprite: Sprite2D = $Sprite2D

var definition: Resource
var target_position: Vector2
var is_moving := false
var navigation_grid = null


func _ready() -> void:
	target_position = global_position
	_apply_definition_visuals()


func _process(delta: float) -> void:
	if not is_moving:
		return

	var direction: Vector2 = (target_position - global_position).normalized()
	var distance: float = global_position.distance_to(target_position)
	if distance > 2.0:
		global_position += direction * movement_speed * delta
		return

	global_position = target_position
	if is_moving:
		is_moving = false
		turn_action_finished.emit(self)


func setup_from_definition(new_definition: Resource) -> void:
	definition = new_definition
	movement_speed = definition.movement_speed
	move_distance_per_turn = definition.move_distance_per_turn
	catch_distance = definition.catch_distance

	if is_node_ready():
		_apply_definition_visuals()


func take_turn(player_position: Vector2) -> void:
	var desired_target: Vector2 = get_turn_target(player_position)
	target_position = _resolve_turn_target(desired_target)

	if global_position.distance_to(target_position) <= 0.5:
		is_moving = false
		turn_action_finished.emit(self)
		return

	is_moving = true


func get_turn_target(_player_position: Vector2) -> Vector2:
	return global_position


func is_touching_point(point: Vector2) -> bool:
	return global_position.distance_to(point) <= catch_distance


func stop_motion() -> void:
	is_moving = false
	target_position = global_position


func snap_to_current_position() -> void:
	target_position = global_position
	is_moving = false


func set_navigation_grid(new_navigation_grid) -> void:
	navigation_grid = new_navigation_grid


func _clamp_to_turn_distance(desired_target: Vector2) -> Vector2:
	var distance: float = global_position.distance_to(desired_target)
	if distance <= move_distance_per_turn:
		return desired_target

	var direction: Vector2 = (desired_target - global_position).normalized()
	return global_position + direction * move_distance_per_turn


func _resolve_turn_target(desired_target: Vector2) -> Vector2:
	if navigation_grid != null:
		return navigation_grid.get_step_towards(global_position, desired_target, move_distance_per_turn)

	return _clamp_to_turn_distance(desired_target)


func _apply_definition_visuals() -> void:
	if definition == null:
		return

	sprite.modulate = definition.tint
