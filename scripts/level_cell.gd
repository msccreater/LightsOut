class_name LevelCell
extends Panel

signal level_cell_pressed()

@onready var label: Label = $Label
@onready var complete_dot: Panel = $CompleteDot

var is_unlocked: bool = false
var is_completed: bool = false:
	set(val):
		if val == is_completed:
			return
		is_completed = val
		complete_dot.visible = is_completed

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if not is_unlocked:
				return
			level_cell_pressed.emit()

func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func _on_mouse_entered() -> void:
	set_default_cursor_shape(CURSOR_POINTING_HAND if is_unlocked else CURSOR_ARROW)

func _on_mouse_exited() -> void:
	set_default_cursor_shape(CURSOR_ARROW)
