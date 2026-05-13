class_name LightCell
extends Panel

signal light_cell_pressed()

var normal_style: StyleBoxFlat = preload("res://assets/style/light_cell_style.tres")
var light_style: StyleBoxFlat = preload("res://assets/style/light_cell_light_style.tres")

var idx: int = -1:
	set(val):
		idx = val

var state: bool = false:
	set(val):
		if val == state:
			return
		state = val
		add_theme_stylebox_override("panel", light_style if state else normal_style)

var last_click_time: float = 0.0

func _init() -> void:
	add_theme_stylebox_override("panel", normal_style)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var cur_time = Time.get_unix_time_from_system()
			if cur_time - last_click_time > 0.1:
				last_click_time = cur_time
				state = !state
				light_cell_pressed.emit()
				var tween := create_tween()
				tween.set_trans(Tween.TRANS_QUAD)
				tween.tween_property(self, "scale", Vector2(0.92, 0.92), 0.05)
				tween.tween_property(self, "scale", Vector2(1, 1), 0.15)

func flash() -> void:
	# 亮度闪烁动画
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	
	modulate = Color(2, 2, 2)  # 高亮
	tween.tween_property(self, "modulate", Color(1, 1, 1), 0.3)
	
	# 缩放反馈
	var tween2 := create_tween()
	tween2.set_trans(Tween.TRANS_BACK)
	tween2.set_ease(Tween.EASE_OUT)
	tween2.tween_property(self, "scale", Vector2(0.92, 0.92), 0.05)
	tween2.tween_property(self, "scale", Vector2(1, 1), 0.2)
