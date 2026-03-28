extends Node

@export var start_screen_scene: PackedScene
@export var end_screen_scene: PackedScene
@export var levels: Array[PackedScene] = []

@onready var level_container: Node = $LevelContainer
@onready var overlay_root: Control = $CanvasLayer/OverlayRoot

var current_level = null
var current_overlay: Control
var current_level_index := -1
var completed_levels := 0


func _ready() -> void:
	_show_start_screen()


func _start_game() -> void:
	completed_levels = 0
	current_level_index = 0
	_load_level(current_level_index)


func _load_level(level_index: int) -> void:
	_clear_level()
	_clear_overlay()

	if level_index < 0 or level_index >= levels.size():
		_show_end_screen(true)
		return

	current_level = levels[level_index].instantiate()
	level_container.add_child(current_level)
	current_level.level_failed.connect(_on_level_failed)
	current_level.level_completed.connect(_on_level_completed)


func _on_level_failed() -> void:
	_clear_level()
	_show_end_screen(false)


func _on_level_completed() -> void:
	completed_levels += 1
	current_level_index += 1
	if current_level_index < levels.size():
		_load_level(current_level_index)
		return

	_clear_level()
	_show_end_screen(true)


func _show_start_screen() -> void:
	_clear_level()
	_clear_overlay()

	current_overlay = start_screen_scene.instantiate() as Control
	overlay_root.add_child(current_overlay)
	if current_overlay.has_signal("start_requested"):
		current_overlay.connect("start_requested", Callable(self, "_start_game"))


func _show_end_screen(did_win: bool) -> void:
	_clear_overlay()

	current_overlay = end_screen_scene.instantiate() as Control
	overlay_root.add_child(current_overlay)
	if current_overlay.has_method("configure"):
		current_overlay.configure(did_win, completed_levels, levels.size())
	if current_overlay.has_signal("restart_requested"):
		current_overlay.connect("restart_requested", Callable(self, "_start_game"))
	if current_overlay.has_signal("back_to_menu_requested"):
		current_overlay.connect("back_to_menu_requested", Callable(self, "_show_start_screen"))


func _clear_level() -> void:
	if current_level != null:
		current_level.queue_free()
		current_level = null


func _clear_overlay() -> void:
	if current_overlay != null:
		current_overlay.queue_free()
		current_overlay = null
