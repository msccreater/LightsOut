extends Control

const LEVELS = [
	'0000001110011100111000000', # 1 - plus
	'0100011100010000000000000', # 2 - corner cross
	'1000001000001000001000001', # 3 - diagonal
	'1010100000101010000010101', # 4 - checkerboard corners
	'0010000100011100000000000', # 5 - T shape
	'1000100000000000000010001', # 6 - four corners
	'0010001110111110111000100', # 7 - diamond
	'1111110001100011000111111', # 8 - frame
	'1000101010001000101010001', # 9 - X
	'1111101110001000111011111', # 10 - hourglass
	'1010101010101010101010101', # 11 - full checkerboard
	'0110011110111111111001100', # 12 - arrow
	'1111110001100011000111111', # 13 - border ring
	'0111011111111111111101110', # 14 - fat diamond
	'1000101010001000101010001', # 15 - scattered
	'1111111111011100011100000', # 16 - heavy top
	'0111001110111110111001110', # 17 - cross thick
	'1111100010001000100011111', # 18 - zigzag
	'1101110001000001000111011', # 19 - inverse diamond
	'1111111111111111111111111', # 20 - all on
];
const GRID_SIZE := 5
const TOTAL_CELLS := 25
var TOTAL_LEVELS = LEVELS.size()

enum Phase { MENU, PLAYING, LEVEL_SELECT, COMPLETE }

var phase: Phase = Phase.MENU
var board: Array[int] = []
var level: int = 0
var moves: int = 0
var is_random: bool = false
var best_scores: Dictionary = {}
var completed_levels: Dictionary = {}
var solver_ans: Array = []
var solver_ans_idx: int = -1
var solver: LightsOutSolver = LightsOutSolver.new()
var light_cell: PackedScene = preload("res://scenes/light_cell.tscn")
var level_cell: PackedScene = preload("res://scenes/level_cell.tscn")

@onready var hud: HBoxContainer = %HUD
@onready var level_value: Label = %LevelValue
@onready var moves_value: Label = %MovesValue
@onready var best_value: Label = %BestValue
@onready var restart_button: Button = %RestartButton
@onready var menu_button: Button = %MenuButton
@onready var solver_button: Button = %SolverButton

@onready var menu_overlay: PanelContainer = %MenuOverlay
@onready var play_button: Button = %PlayButton
@onready var level_select_btn: Button = %LevelSelectBtn
@onready var random_btn: Button = %RandomBtn
@onready var level_select_overlay: PanelContainer = %LevelSelectOverlay
@onready var close_btn: Button = %CloseBtn
@onready var complete_overlay: PanelContainer = %CompleteOverlay

@onready var complete_title: Label = %CompleteTitle
@onready var complete_sub: Label = %CompleteSub
@onready var complete_record: Label = %CompleteRecord
@onready var complete_next_btn: Button = %CompleteNextBtn
@onready var complete_retry_btn: Button = %CompleteRetryBtn
@onready var complete_menu_btn: Button = %CompleteMenuBtn

@onready var board_container: GridContainer = %BoardContainer
@onready var level_grid: GridContainer = %LevelGrid
@onready var auto_solve_timer: Timer = $AutoSolveTimer

func _ready() -> void:
	play_button.pressed.connect(_on_play_btn_pressed)
	level_select_btn.pressed.connect(_on_select_level_btn_pressed)
	random_btn.pressed.connect(_on_random_btn_pressed)
	#选关按钮注册
	close_btn.pressed.connect(_on_levels_back_btn_pressed)
	#游戏中HUD板钮注册
	restart_button.pressed.connect(_on_restart_btn_pressed)
	menu_button.pressed.connect(_on_menu_btn_pressed)
	solver_button.pressed.connect(_on_solver_btn_pressed)
	auto_solve_timer.timeout.connect(_solve_step)
	#完成界面按钮注册
	complete_next_btn.pressed.connect(_on_next_btn_pressed)
	complete_retry_btn.pressed.connect(_on_retry_btn_pressed)
	complete_menu_btn.pressed.connect(_on_complete_menu_btn_pressed)
	_load_save()
	_init_board_cells()
	_init_level_grid()
	_show_menu()

func _init_board_cells() -> void:
	for child in board_container.get_children():
		child.queue_free()
	for i in range(TOTAL_CELLS):
		#var cell = LightCell.new()
		var cell: LightCell = light_cell.instantiate()
		cell.name = "Cell_%d" % i
		cell.idx = i
		cell.light_cell_pressed.connect(_on_light_cell_pressed.bind(i))
		board_container.add_child(cell)

func _init_level_grid() -> void:
	for child in level_grid.get_children():
		child.queue_free()
	for i in range(TOTAL_LEVELS):
		var cell: LevelCell = level_cell.instantiate()
		level_grid.add_child(cell)
		cell.label.text = str(i + 1)
		
		var is_unlocked := (i == 0) or completed_levels.has(i - 1)
		var is_completed := completed_levels.has(i)
		var is_current := (i == level) and not is_random
		
		cell.is_unlocked = is_unlocked
		
		# 样式设置 (通过 theme_type_variation 或直接修改)
		if is_current:
			cell.label.add_theme_color_override("font_color", Color("#38bdf8"))
		elif not is_unlocked:
			cell.modulate = Color(1, 1, 1, 0.35)
		
		if is_completed:
			cell.is_completed = true
		
		cell.level_cell_pressed.connect(_on_level_selected.bind(i))
	
	# 随机模式按钮
	var random_cell: LevelCell = level_cell.instantiate()
	level_grid.add_child(random_cell)
	random_cell.label.text = "?"
	random_cell.is_unlocked = true
	random_cell.label.add_theme_color_override("font_color", Color("#38bdf8"))
	random_cell.level_cell_pressed.connect(_start_random)

# ========== 游戏逻辑 ==========
func _parse_level(level_str: String) -> Array[int]:
	var result: Array[int] = []
	for ch in level_str:
		result.append(1 if ch == "1" else 0)
	return result

func _generate_random() -> Array[int]:
	var new_board: Array[int] = []
	new_board.resize(TOTAL_CELLS)
	new_board.fill(0)
	
	var used := {}
	var click_count := randi_range(5, 16)
	var count := 0
	while count < click_count:
		var idx := randi_range(0, TOTAL_CELLS - 1)
		if not used.has(idx):
			used[idx] = true
			_toggle_cell(new_board, idx)
			count += 1
	
	# 确保不是全灭
	var has_on := false
	for v in new_board:
		if v == 1:
			has_on = true
			break
	if not has_on:
		return _generate_random()
	
	return new_board

func _toggle_cell(b: Array[int], idx: int) -> void:
	var row := idx / GRID_SIZE
	var col := idx % GRID_SIZE
	
	b[idx] ^= 1
	if row > 0: b[idx - GRID_SIZE] ^= 1
	if row < GRID_SIZE - 1: b[idx + GRID_SIZE] ^= 1
	if col > 0: b[idx - 1] ^= 1
	if col < GRID_SIZE - 1: b[idx + 1] ^= 1

func _is_solved(b: Array[int]) -> bool:
	for v in b:
		if v == 1:
			return false
	return true

# ========== 渲染更新 ==========
func _update_board_display() -> void:
	var cells := board_container.get_children()
	for i in range(TOTAL_CELLS):
		var cell: LightCell = cells[i]
		cell.state = (board[i] == 1)

func _update_hud() -> void:
	level_value.text = "~" if is_random else str(level + 1)
	moves_value.text = str(moves)
	
	var key := "random" if is_random else str(level)
	best_value.text = str(best_scores.get(key, "-"))

func _flash_cells(indices: Array[int]) -> void:
	var cells := board_container.get_children()
	for idx in indices:
		var cell: LightCell = cells[idx]
		cell.flash()

# ========== 状态切换 ==========
func _show_menu() -> void:
	phase = Phase.MENU
	hud.visible = false
	menu_overlay.visible = true
	level_select_overlay.visible = false
	complete_overlay.visible = false

func _show_playing() -> void:
	phase = Phase.PLAYING
	hud.visible = true
	menu_overlay.visible = false
	level_select_overlay.visible = false
	complete_overlay.visible = false

func _show_level_select() -> void:
	phase = Phase.LEVEL_SELECT
	_init_level_grid()  # 刷新状态
	hud.visible = false
	menu_overlay.visible = false
	level_select_overlay.visible = true
	complete_overlay.visible = false

func _show_complete() -> void:
	phase = Phase.COMPLETE
	hud.visible = true
	
	# 计算记录
	var key := "random" if is_random else str(level)
	var is_record := false
	if not best_scores.has(key) or moves < best_scores[key]:
		best_scores[key] = moves
		is_record = true
	
	if not is_random:
		completed_levels[level] = true
	
	_save_game()
	_update_hud()
	
	complete_title.text = "Level Complete!" if not is_random else "All Lights Off!"
	complete_sub.text = "%d moves" % moves
	complete_record.visible = is_record
	complete_next_btn.visible = (not is_random) and (level + 1 < TOTAL_LEVELS)
	
	complete_overlay.visible = true

# ========== 游戏控制 ==========
func start_level(level_idx: int) -> void:
	level = level_idx
	is_random = false
	board = _parse_level(LEVELS[level_idx])
	moves = 0
	auto_solve_timer.stop()
	solver_ans.clear()
	solver_ans_idx = -1
	_update_board_display()
	_update_hud()
	_show_playing()

func _start_random() -> void:
	is_random = true
	board = _generate_random()
	moves = 0
	auto_solve_timer.stop()
	solver_ans.clear()
	solver_ans_idx = -1
	_update_board_display()
	_update_hud()
	_show_playing()

func restart_current() -> void:
	if is_random:
		_start_random()
	else:
		start_level(level)

func _auto_solve() -> void:
	if solver_ans_idx >= 0 and solver_ans_idx < solver_ans.size():
		if auto_solve_timer.is_stopped():
			auto_solve_timer.start()
		else:
			auto_solve_timer.stop()
		return
	solver_ans.clear()
	solver_ans = solver.solve(board)
	if solver_ans.is_empty():
		return
	solver_ans_idx = 0
	auto_solve_timer.start()

func _solve_step() -> void:	
	if solver_ans_idx >= solver_ans.size():
		solver_ans_idx = -1
		return
	var pos = solver_ans[solver_ans_idx]
	var idx = pos.x * 5 + pos.y
	_on_light_cell_pressed(idx)
	solver_ans_idx += 1
	auto_solve_timer.start()

# ========== 事件处理 ==========
func _on_light_cell_pressed(idx: int) -> void:
	if phase != Phase.PLAYING:
		return
	moves += 1
	_toggle_cell(board, idx)
	
	var row := idx / GRID_SIZE
	var col := idx % GRID_SIZE
	var changed: Array[int] = [idx]
	if row > 0: changed.append(idx - GRID_SIZE)
	if row < GRID_SIZE - 1: changed.append(idx + GRID_SIZE)
	if col > 0: changed.append(idx - 1)
	if col < GRID_SIZE - 1: changed.append(idx + 1)
	
	_update_board_display()
	_flash_cells(changed)
	_update_hud()
	
	if _is_solved(board):
		_show_complete()

func _on_level_selected(level_idx: int) -> void:
	start_level(level_idx)

# ========== 存档 ==========
func _save_game() -> void:
	var config := ConfigFile.new()
	config.set_value("game", "best_scores", best_scores)
	config.set_value("game", "completed_levels", completed_levels)
	config.save("user://lights_out_save.cfg")

func _load_save() -> void:
	var config := ConfigFile.new()
	var err := config.load("user://lights_out_save.cfg")
	if err == OK:
		best_scores = config.get_value("game", "best_scores", {})
		completed_levels = config.get_value("game", "completed_levels", {})

# ========== 按钮连接 ==========
func _on_play_btn_pressed() -> void:
	# 找到第一个未完成的关卡
	var start_idx := 0
	for i in range(TOTAL_LEVELS):
		if not completed_levels.has(i):
			start_idx = i
			break
	start_level(start_idx)

func _on_select_level_btn_pressed() -> void:
	_show_level_select()

func _on_random_btn_pressed() -> void:
	_start_random()

func _on_restart_btn_pressed() -> void:
	restart_current()

func _on_menu_btn_pressed() -> void:
	_show_menu()

func _on_solver_btn_pressed() -> void:
	_auto_solve()

func _on_levels_back_btn_pressed() -> void:
	_show_menu()

func _on_next_btn_pressed() -> void:
	if level + 1 < TOTAL_LEVELS:
		start_level(level + 1)

func _on_retry_btn_pressed() -> void:
	restart_current()

func _on_complete_menu_btn_pressed() -> void:
	_show_menu()
