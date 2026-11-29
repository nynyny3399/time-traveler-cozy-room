class_name WindowController
extends Node

## 雙模式桌面視窗控制器
## 支援：
## - Mini Mode (420x260)：無邊框浮動視窗、可拖曳移動、可切換 Always On Top。
## - Full Mode (1280x720)：標準視窗，用於整理、圖鑑與軟裝切換。

const MINI_SIZE: Vector2i = Vector2i(420, 260)
const FULL_SIZE: Vector2i = Vector2i(1280, 720)
const SCREEN_MARGIN: Vector2i = Vector2i(32, 48)

var _is_mini_mode: bool = false
var _is_always_on_top: bool = false
var _is_dragging: bool = false
var _drag_mouse_offset: Vector2i = Vector2i.ZERO

var _has_saved_mini_pos: bool = false
var _saved_mini_pos: Vector2i = Vector2i.ZERO
var _has_saved_full_pos: bool = false
var _saved_full_pos: Vector2i = Vector2i.ZERO


func _ready() -> void:
	# 啟動時以 Full Mode 為預設，確保主視窗尺寸與 content_scale_size 同步
	_apply_window_mode(false, true)


func is_mini_mode() -> bool:
	return _is_mini_mode


func is_always_on_top() -> bool:
	return _is_always_on_top


func toggle_window_mode() -> void:
	set_mini_mode(not _is_mini_mode)


func set_mini_mode(enabled: bool) -> void:
	if _is_mini_mode == enabled:
		return
	# 切換前先記住目前視窗位置
	var current_pos: Vector2i = DisplayServer.window_get_position()
	if _is_mini_mode:
		_saved_mini_pos = current_pos
		_has_saved_mini_pos = true
	else:
		_saved_full_pos = current_pos
		_has_saved_full_pos = true

	_is_dragging = false
	_apply_window_mode(enabled, false)


func toggle_always_on_top() -> void:
	set_always_on_top(not _is_always_on_top)


func set_always_on_top(enabled: bool) -> void:
	_is_always_on_top = enabled
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, enabled)
	EventBus.always_on_top_changed.emit(_is_always_on_top)


## 綁定於 TopBar 或背景 Control 的 gui_input，用於無邊框視窗拖曳
func handle_drag_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_btn: InputEventMouseButton = event as InputEventMouseButton
		if mouse_btn.button_index == MOUSE_BUTTON_LEFT:
			if mouse_btn.pressed:
				_is_dragging = true
				_drag_mouse_offset = DisplayServer.mouse_get_position() - DisplayServer.window_get_position()
			else:
				_is_dragging = false
	elif event is InputEventMouseMotion and _is_dragging:
		var target_pos: Vector2i = DisplayServer.mouse_get_position() - _drag_mouse_offset
		DisplayServer.window_set_position(target_pos)


func _apply_window_mode(mini: bool, is_initial: bool) -> void:
	_is_mini_mode = mini
	var target_size: Vector2i = MINI_SIZE if mini else FULL_SIZE
	var win: Window = get_window()
	var screen_idx: int = DisplayServer.window_get_current_screen()
	var usable_rect: Rect2i = DisplayServer.screen_get_usable_rect(screen_idx)

	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, mini)
	DisplayServer.window_set_size(target_size)
	if win != null:
		win.content_scale_size = target_size

	if not is_initial:
		if mini:
			if _has_saved_mini_pos:
				DisplayServer.window_set_position(_saved_mini_pos)
			else:
				var bottom_right: Vector2i = usable_rect.position + usable_rect.size - target_size - SCREEN_MARGIN
				DisplayServer.window_set_position(bottom_right)
		else:
			if _has_saved_full_pos:
				DisplayServer.window_set_position(_saved_full_pos)
			else:
				var centered: Vector2i = usable_rect.position + (usable_rect.size - target_size) / 2
				DisplayServer.window_set_position(centered)

	# 確保 Always On Top 狀態在切換邊框旗標後仍維持一致
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, _is_always_on_top)
	EventBus.window_mode_changed.emit(_is_mini_mode)
