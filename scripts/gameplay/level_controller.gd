extends Node2D

const NavigationGridScript = preload("res://scripts/gameplay/navigation/navigation_grid.gd")

signal level_failed
signal level_completed

@export var player_scene: PackedScene
@export var level_title := "Level"
@export var navigation_origin := Vector2.ZERO
@export var navigation_world_size := Vector2(1152.0, 648.0)
@export var navigation_cell_size := 64.0

@onready var player_spawn: Marker2D = $Markers/PlayerSpawn
@onready var enemy_spawns_root: Node = $Markers/EnemySpawns
@onready var goal_point: Marker2D = $Markers/GoalPoint
@onready var walls_root: Node2D = $Environment/Walls
@onready var actors_root: Node2D = $Actors
@onready var enemies_root: Node2D = $Actors/Enemies
@onready var level_label: Label = $CanvasLayer/HUD/LevelLabel
@onready var turn_status: Label = $CanvasLayer/HUD/TurnStatus
@onready var next_turn_button: Button = $CanvasLayer/HUD/NextTurnButton

var player = null
var enemies: Array = []
var pending_enemy_actions := 0
var is_enemy_turn_in_progress := false
var is_game_over := false
var is_level_complete := false
var navigation_grid = null


func _ready() -> void:
	_build_navigation_grid()
	_spawn_player()
	_spawn_enemies()
	_connect_ui()
	_update_ui()


func _process(_delta: float) -> void:
	if is_game_over or is_level_complete:
		return

	if _is_player_caught():
		_trigger_game_over()
	elif _has_player_reached_goal():
		complete_level()


func complete_level() -> void:
	if is_game_over or is_level_complete:
		return

	is_level_complete = true
	_stop_all_motion()
	level_completed.emit()


func _spawn_player() -> void:
	if player_scene == null:
		return

	player = player_scene.instantiate()
	if player == null:
		return

	actors_root.add_child(player)
	player.global_position = player_spawn.global_position
	player.snap_to_current_position()
	player.set_navigation_grid(navigation_grid)
	player.turn_state_changed.connect(_on_player_turn_state_changed)
	player.movement_finished.connect(_on_player_movement_finished)
	player.start_turn()


func _spawn_enemies() -> void:
	enemies.clear()

	for child in enemy_spawns_root.get_children():
		if child.get_script() == null:
			continue

		var spawn_point = child
		if spawn_point.enemy_definition == null or spawn_point.enemy_definition.enemy_scene == null:
			continue

		var enemy = spawn_point.enemy_definition.enemy_scene.instantiate()
		if enemy == null:
			continue

		enemies_root.add_child(enemy)
		enemy.global_position = spawn_point.global_position
		enemy.snap_to_current_position()
		enemy.set_navigation_grid(navigation_grid)
		enemy.setup_from_definition(spawn_point.enemy_definition)
		enemy.turn_action_finished.connect(_on_enemy_turn_action_finished)
		enemies.append(enemy)


func _connect_ui() -> void:
	level_label.text = level_title
	next_turn_button.pressed.connect(_on_next_turn_button_pressed)


func _on_next_turn_button_pressed() -> void:
	if is_game_over or is_enemy_turn_in_progress or player == null:
		return

	if player.can_move_this_turn or player.is_moving:
		return

	_start_enemy_turn()


func _on_player_turn_state_changed() -> void:
	_update_ui()


func _on_player_movement_finished() -> void:
	_update_ui()


func _on_enemy_turn_action_finished(_enemy) -> void:
	if not is_enemy_turn_in_progress:
		return

	pending_enemy_actions -= 1
	if _is_player_caught():
		_trigger_game_over()
		return

	if pending_enemy_actions <= 0:
		_finish_enemy_turn()


func _start_enemy_turn() -> void:
	is_enemy_turn_in_progress = true
	pending_enemy_actions = enemies.size()
	_update_ui()

	if pending_enemy_actions == 0:
		_finish_enemy_turn()
		return

	for enemy in enemies:
		enemy.take_turn(player.global_position)


func _finish_enemy_turn() -> void:
	if is_game_over:
		return

	is_enemy_turn_in_progress = false
	player.start_turn()
	_update_ui()


func _is_player_caught() -> bool:
	if player == null:
		return false

	for enemy in enemies:
		if enemy.is_touching_point(player.global_position):
			return true

	return false


func _trigger_game_over() -> void:
	if is_level_complete:
		return

	is_game_over = true
	is_enemy_turn_in_progress = false
	_stop_all_motion()
	_update_ui()
	level_failed.emit()


func _stop_all_motion() -> void:
	if player != null:
		player.stop_motion()

	for enemy in enemies:
		enemy.stop_motion()


func _has_player_reached_goal() -> bool:
	if player == null or goal_point == null:
		return false

	return player.global_position.distance_to(goal_point.global_position) <= goal_point.activation_radius


func _build_navigation_grid() -> void:
	navigation_grid = NavigationGridScript.new()
	navigation_grid.configure(navigation_origin, navigation_world_size, navigation_cell_size, walls_root)


func _update_ui() -> void:
	if is_game_over:
		turn_status.text = "Game Over: wrog zlapal gracza"
		next_turn_button.disabled = true
	elif is_enemy_turn_in_progress:
		turn_status.text = "Tura wrogow: przeciwnicy ruszaja sie"
		next_turn_button.disabled = true
	elif player == null:
		turn_status.text = "Ladowanie poziomu"
		next_turn_button.disabled = true
	elif player.can_move_this_turn:
		turn_status.text = "Tura gracza: kliknij, aby wykonac ruch"
		next_turn_button.disabled = true
	elif player.is_moving:
		turn_status.text = "Gracz wykonuje ruch"
		next_turn_button.disabled = true
	else:
		turn_status.text = "Ruch wykonany: kliknij Next Turn"
		next_turn_button.disabled = false
