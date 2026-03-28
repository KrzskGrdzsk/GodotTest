extends Control

signal restart_requested
signal back_to_menu_requested

@onready var title_label: Label = $Panel/TitleLabel
@onready var detail_label: Label = $Panel/DetailLabel
@onready var restart_button: Button = $Panel/RestartButton
@onready var menu_button: Button = $Panel/MenuButton


func _ready() -> void:
	restart_button.pressed.connect(_on_restart_button_pressed)
	menu_button.pressed.connect(_on_menu_button_pressed)


func configure(did_win: bool, cleared_levels: int, total_levels: int) -> void:
	if did_win:
		title_label.text = "Koniec gry"
		detail_label.text = "Udalo sie przejsc %d z %d leveli." % [cleared_levels, total_levels]
	else:
		title_label.text = "Game Over"
		detail_label.text = "Wrog dopadl gracza. Sprobuj jeszcze raz."


func _on_restart_button_pressed() -> void:
	restart_requested.emit()


func _on_menu_button_pressed() -> void:
	back_to_menu_requested.emit()
