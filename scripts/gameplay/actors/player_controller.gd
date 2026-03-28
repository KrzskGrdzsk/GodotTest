extends CharacterBody2D

signal turn_state_changed
signal movement_finished

@export var speed := 200.0
@export var move_distance_per_turn := 150.0

var target_position: Vector2
var can_move_this_turn := true
var has_acted_this_turn := false
var is_moving := false
var navigation_grid = null


func _ready() -> void:
	target_position = global_position
	turn_state_changed.emit()


func _input(event: InputEvent) -> void:
	if not can_move_this_turn or is_moving:
		return

	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event == null or not mouse_event.pressed or mouse_event.button_index != MOUSE_BUTTON_LEFT:
		return

	var requested_position: Vector2 = mouse_event.position
	target_position = _resolve_turn_target(requested_position)
	if global_position.distance_to(target_position) <= 0.5:
		return

	can_move_this_turn = false
	has_acted_this_turn = true
	is_moving = true
	turn_state_changed.emit()


func _process(delta: float) -> void:
	if not is_moving:
		return

	var direction: Vector2 = (target_position - global_position).normalized()
	var distance: float = global_position.distance_to(target_position)
	if distance > 2.0:
		global_position += direction * speed * delta
		return

	global_position = target_position
	if is_moving:
		is_moving = false
		movement_finished.emit()
		turn_state_changed.emit()


func start_turn() -> void:
	can_move_this_turn = true
	has_acted_this_turn = false
	is_moving = false
	target_position = global_position
	turn_state_changed.emit()


func stop_motion() -> void:
	can_move_this_turn = false
	is_moving = false
	target_position = global_position
	turn_state_changed.emit()


func snap_to_current_position() -> void:
	target_position = global_position
	is_moving = false


func set_navigation_grid(new_navigation_grid) -> void:
	navigation_grid = new_navigation_grid


func _resolve_turn_target(requested_position: Vector2) -> Vector2:
	if navigation_grid != null:
		return navigation_grid.get_step_towards(global_position, requested_position, move_distance_per_turn)

	var distance: float = global_position.distance_to(requested_position)
	if distance > move_distance_per_turn:
		var direction: Vector2 = (requested_position - global_position).normalized()
		return global_position + direction * move_distance_per_turn

	return requested_position
