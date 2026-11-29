class_name WindowController
extends Node

## 雙模式桌面視窗控制器（16:9 單視窗平滑展開，非全螢幕）
## 支援：
## - Mini Mode (420x236)：無邊框浮動小窗、可拖曳移動、可切換 Always On Top。
## - Expand Mode (預設 864x486)：可在 640x360 至約螢幕一半大小之間自由調整視窗尺寸，並記憶玩家設定。

const DESIGN_SIZE: Vector2i = Vector2i(1280, 720)
const MINI_SIZE: Vector2i = Vector2i(420, 236)
const EXPAND_MIN_SIZE: Vector2i = Vector2i(640, 360)
const EXPAND_DEFAULT_SIZE: Vector2i = Vector2i(864, 486)
const EXPAND_MAX_WIDTH_RATIO: float = 0.55
const EXPAND_MAX_HEIGHT_RATIO: float = 0.55
const SCREEN_MARGIN: Vector2i = Vector2i(32, 48)
const MINI_MAX_FPS: int = 30
const EXPAND_MAX_FPS: int = 60

var _is_mini_mode: bool = false
var _is_always_on_top: bool = false
var _is_dragging: bool = false
var _drag_mouse_offset: Vector2i = Vector2i.ZERO
var _is_applying_mode: bool = false
var _save_debounce_timer: Timer = null

var _has_saved_mini_pos: bool = false
var _saved_mini_pos: Vector2i = Vector2i.ZERO
var _has_saved_expand_pos: bool = false
var _saved_expand_pos: Vector2i = Vector2i.ZERO
var _has_saved_expand_size: bool = false
var _saved_expand_size: Vector2i = EXPAND_DEFAULT_SIZE


func _ready() -> void:
	_save_debounce_timer = Timer.new()
	_save_debounce_timer.one_shot = true
	_save_debounce_timer.wait_time = 0.35
	_save_debounce_timer.timeout.connect(_persist_window_prefs)
	add_child(_save_debounce_timer)

	_load_saved_window_prefs()

	var win: Window = get_window()
	if win != null and not win.size_changed.is_connected(_on_window_size_changed):
		win.size_changed.connect(_on_window_size_changed)
	# 啟動時以 Expand Mode 為預設，並依當前螢幕動態套用半螢幕上限與已儲存設定
	_apply_window_mode(false, true)
	EventBus.always_on_top_changed.emit(_is_always_on_top)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_capture_current_window_state()
		_persist_window_prefs()


func is_mini_mode() -> bool:
	return _is_mini_mode


func is_always_on_top() -> bool:
	return _is_always_on_top


func toggle_window_mode() -> void:
	set_mini_mode(not _is_mini_mode)


func set_mini_mode(enabled: bool) -> void:
	if _is_mini_mode == enabled:
		return
	# 切換前先記住目前視窗位置與展開模式下的自訂尺寸
	_capture_current_window_state()

	_is_dragging = false
	_apply_window_mode(enabled, false)
	_schedule_save_prefs()


func toggle_always_on_top() -> void:
	set_always_on_top(not _is_always_on_top)


func set_always_on_top(enabled: bool) -> void:
	_is_always_on_top = enabled
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, enabled)
	EventBus.always_on_top_changed.emit(_is_always_on_top)
	_schedule_save_prefs()


## 綁定於 TopBar 或背景 Control 的 gui_input，用於無邊框視窗拖曳
func handle_drag_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_btn: InputEventMouseButton = event as InputEventMouseButton
		if mouse_btn.button_index == MOUSE_BUTTON_LEFT:
			if mouse_btn.pressed:
				_is_dragging = true
				_drag_mouse_offset = DisplayServer.mouse_get_position() - DisplayServer.window_get_position()
			else:
				if _is_dragging:
					_is_dragging = false
					_capture_current_window_state()
					_schedule_save_prefs()
	elif event is InputEventMouseMotion and _is_dragging:
		var target_pos: Vector2i = DisplayServer.mouse_get_position() - _drag_mouse_offset
		DisplayServer.window_set_position(target_pos)


func _on_window_size_changed() -> void:
	if _is_applying_mode or _is_mini_mode:
		return
	var current_size: Vector2i = DisplayServer.window_get_size()
	if current_size.x >= EXPAND_MIN_SIZE.x and current_size.y >= EXPAND_MIN_SIZE.y:
		_saved_expand_size = current_size
		_has_saved_expand_size = true
		_schedule_save_prefs()


func _capture_current_window_state() -> void:
	var current_pos: Vector2i = DisplayServer.window_get_position()
	if _is_mini_mode:
		_saved_mini_pos = current_pos
		_has_saved_mini_pos = true
	else:
		_saved_expand_pos = current_pos
		_has_saved_expand_pos = true
		var current_size: Vector2i = DisplayServer.window_get_size()
		if current_size.x >= EXPAND_MIN_SIZE.x and current_size.y >= EXPAND_MIN_SIZE.y:
			_saved_expand_size = current_size
			_has_saved_expand_size = true


func _schedule_save_prefs() -> void:
	if _save_debounce_timer != null:
		_save_debounce_timer.start()


func _load_saved_window_prefs() -> void:
	var prefs: Dictionary = SaveManager.get_window_prefs()
	if prefs.is_empty():
		return
	_is_always_on_top = bool(prefs.get("always_on_top", false))
	var size_arr: Variant = prefs.get("expand_size", [])
	if size_arr is Array and (size_arr as Array).size() == 2:
		var arr: Array = size_arr as Array
		_saved_expand_size = Vector2i(int(arr[0]), int(arr[1]))
		_has_saved_expand_size = true
	var expand_pos_arr: Variant = prefs.get("expand_pos", [])
	if expand_pos_arr is Array and (expand_pos_arr as Array).size() == 2:
		var arr: Array = expand_pos_arr as Array
		_saved_expand_pos = Vector2i(int(arr[0]), int(arr[1]))
		_has_saved_expand_pos = true
	var mini_pos_arr: Variant = prefs.get("mini_pos", [])
	if mini_pos_arr is Array and (mini_pos_arr as Array).size() == 2:
		var arr: Array = mini_pos_arr as Array
		_saved_mini_pos = Vector2i(int(arr[0]), int(arr[1]))
		_has_saved_mini_pos = true


func _persist_window_prefs() -> void:
	var prefs: Dictionary = {
		"always_on_top": _is_always_on_top,
	}
	if _has_saved_expand_size:
		prefs["expand_size"] = [_saved_expand_size.x, _saved_expand_size.y]
	if _has_saved_expand_pos:
		prefs["expand_pos"] = [_saved_expand_pos.x, _saved_expand_pos.y]
	if _has_saved_mini_pos:
		prefs["mini_pos"] = [_saved_mini_pos.x, _saved_mini_pos.y]
	SaveManager.save_window_prefs(prefs)


func _clamp_pos_to_screen(pos: Vector2i, win_size: Vector2i, usable_rect: Rect2i) -> Vector2i:
	var min_x: int = usable_rect.position.x
	var min_y: int = usable_rect.position.y
	var max_x: int = maxi(min_x, usable_rect.position.x + usable_rect.size.x - win_size.x)
	var max_y: int = maxi(min_y, usable_rect.position.y + usable_rect.size.y - win_size.y)
	return Vector2i(clampi(pos.x, min_x, max_x), clampi(pos.y, min_y, max_y))


func _compute_expand_max_size(usable_rect: Rect2i) -> Vector2i:
	# 依螢幕可用範圍動態計算上限，維持 16:9 且不超過螢幕約一半大小
	var max_w_from_width: int = int(round(float(usable_rect.size.x) * EXPAND_MAX_WIDTH_RATIO))
	var max_h_from_height: int = int(round(float(usable_rect.size.y) * EXPAND_MAX_HEIGHT_RATIO))
	var max_w_from_height: int = int(round(float(max_h_from_height) * 16.0 / 9.0))
	var max_w: int = mini(max_w_from_width, max_w_from_height)
	max_w = maxi(max_w, EXPAND_MIN_SIZE.x)
	var max_h: int = maxi(int(round(float(max_w) * 9.0 / 16.0)), EXPAND_MIN_SIZE.y)
	return Vector2i(max_w, max_h)


func _clamp_size(size: Vector2i, min_size: Vector2i, max_size: Vector2i) -> Vector2i:
	return Vector2i(
		clampi(size.x, min_size.x, max_size.x),
		clampi(size.y, min_size.y, max_size.y)
	)


func _apply_window_mode(mini: bool, is_initial: bool) -> void:
	_is_applying_mode = true
	_is_mini_mode = mini
	var win: Window = get_window()
	var screen_idx: int = DisplayServer.window_get_current_screen()
	var usable_rect: Rect2i = DisplayServer.screen_get_usable_rect(screen_idx)

	var target_size: Vector2i = MINI_SIZE
	if mini:
		# 先解除 Expand Mode 的最小／最大尺寸限制，再縮小至 Mini Mode
		DisplayServer.window_set_min_size(MINI_SIZE)
		DisplayServer.window_set_max_size(MINI_SIZE)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED, true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		DisplayServer.window_set_size(MINI_SIZE)
		if win != null:
			win.content_scale_size = MINI_SIZE
	else:
		var expand_max: Vector2i = _compute_expand_max_size(usable_rect)
		var desired_size: Vector2i = _saved_expand_size if _has_saved_expand_size else EXPAND_DEFAULT_SIZE
		target_size = _clamp_size(desired_size, EXPAND_MIN_SIZE, expand_max)

		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED, false)
		DisplayServer.window_set_min_size(EXPAND_MIN_SIZE)
		DisplayServer.window_set_max_size(expand_max)
		DisplayServer.window_set_size(target_size)
		if win != null:
			# 維持 1280x720 邏輯座標系，讓玩家自訂視窗大小時整體等比平滑縮放
			win.content_scale_size = DESIGN_SIZE

	# 掛機省電：Mini Mode 降為 30 FPS，Expand Mode 恢復 60 FPS
	Engine.max_fps = MINI_MAX_FPS if mini else EXPAND_MAX_FPS

	if mini:
		if _has_saved_mini_pos:
			DisplayServer.window_set_position(_clamp_pos_to_screen(_saved_mini_pos, target_size, usable_rect))
		else:
			var bottom_right: Vector2i = usable_rect.position + usable_rect.size - target_size - SCREEN_MARGIN
			DisplayServer.window_set_position(bottom_right)
	else:
		if _has_saved_expand_pos:
			DisplayServer.window_set_position(_clamp_pos_to_screen(_saved_expand_pos, target_size, usable_rect))
		else:
			var centered: Vector2i = usable_rect.position + (usable_rect.size - target_size) / 2
			DisplayServer.window_set_position(centered)

	# 確保 Always On Top 狀態在切換邊框旗標後仍維持一致
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, _is_always_on_top)
	_is_applying_mode = false
	EventBus.window_mode_changed.emit(_is_mini_mode)
