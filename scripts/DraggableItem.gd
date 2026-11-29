class_name DraggableItem
extends Control

## 可整理物品元件 (DraggableItem)
## 支援：
## - 最上層優先抓取（利用 Control 節點繪製與事件攔截順序 + move_to_front）
## - 滑鼠拖曳進分類箱
## - 單擊物件觸發拋物線自動飛入對應分類箱（省力操作）
## - 缺失圖片時自動產生圓角色塊＋名稱佔位，絕不崩潰

signal drag_started(item_node: DraggableItem)
signal drag_moved(item_node: DraggableItem, pointer_global_pos: Vector2)
signal drag_released(item_node: DraggableItem, pointer_global_pos: Vector2)
signal quick_clicked(item_node: DraggableItem)

const ITEM_SIZE: Vector2 = Vector2(116.0, 116.0)
const DRAG_THRESHOLD: float = 8.0

var item_data: ItemData = null
var is_locked: bool = false

var _is_pressed: bool = false
var _is_dragging: bool = false
var _press_global_pos: Vector2 = Vector2.ZERO
var _drag_offset: Vector2 = Vector2.ZERO
var _home_position: Vector2 = Vector2.ZERO
var _home_rotation_deg: float = 0.0

var _visual_root: PanelContainer = null
var _motion_tween: Tween = null


func _ready() -> void:
	custom_minimum_size = ITEM_SIZE
	size = ITEM_SIZE
	pivot_offset = ITEM_SIZE * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func setup(data: ItemData, initial_pos: Vector2, initial_rot_deg: float) -> void:
	item_data = data
	_home_position = initial_pos
	_home_rotation_deg = initial_rot_deg
	position = initial_pos
	rotation_degrees = initial_rot_deg
	pivot_offset = ITEM_SIZE * 0.5
	tooltip_text = data.display_name if data != null else ""
	_build_visual()


func _build_visual() -> void:
	for child: Node in get_children():
		child.queue_free()

	_visual_root = PanelContainer.new()
	_visual_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_visual_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_visual_root)

	var style: StyleBoxFlat = StyleBoxFlat.new()
	var is_rare: bool = item_data != null and item_data.is_rare
	style.bg_color = Color(0.22, 0.19, 0.17, 0.22)
	style.border_width_left = 3 if is_rare else 2
	style.border_width_top = 3 if is_rare else 2
	style.border_width_right = 3 if is_rare else 2
	style.border_width_bottom = 3 if is_rare else 2
	style.border_color = Color(0.98, 0.84, 0.42, 0.95) if is_rare else Color(0.96, 0.93, 0.88, 0.55)
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_right = 14
	style.corner_radius_bottom_left = 14
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.24)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 4)
	_visual_root.add_theme_stylebox_override("panel", style)

	var tex: Texture2D = item_data.load_icon() if item_data != null else null
	if tex != null:
		var tex_rect: TextureRect = TextureRect.new()
		tex_rect.texture = tex
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_visual_root.add_child(tex_rect)
	else:
		# 圖檔缺失時自動建立安全色塊＋文字佔位，確保不崩潰
		style.bg_color = Color(0.68, 0.56, 0.48, 0.95)
		var fallback_label: Label = Label.new()
		fallback_label.text = item_data.display_name if item_data != null else "未知物品"
		fallback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fallback_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fallback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fallback_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_visual_root.add_child(fallback_label)


func _gui_input(event: InputEvent) -> void:
	if is_locked:
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_is_pressed = true
				_is_dragging = false
				_press_global_pos = mb.global_position
				_drag_offset = global_position - mb.global_position
				move_to_front()
				_play_scale_tween(Vector2(1.06, 0.94), 0.07)
				accept_event()
			elif _is_pressed:
				_is_pressed = false
				if _is_dragging:
					_is_dragging = false
					drag_released.emit(self, mb.global_position)
				else:
					quick_clicked.emit(self)
				accept_event()
	elif event is InputEventMouseMotion and _is_pressed:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if not _is_dragging:
			if mm.global_position.distance_to(_press_global_pos) >= DRAG_THRESHOLD:
				_is_dragging = true
				_home_position = position
				_home_rotation_deg = rotation_degrees
				_kill_motion_tween()
				var pickup_tween: Tween = create_tween()
				pickup_tween.set_parallel(true)
				pickup_tween.set_ease(Tween.EASE_OUT)
				pickup_tween.set_trans(Tween.TRANS_BACK)
				pickup_tween.tween_property(self, "scale", Vector2(1.10, 1.10), 0.12)
				pickup_tween.tween_property(self, "rotation_degrees", 0.0, 0.12)
				drag_started.emit(self)
		if _is_dragging:
			global_position = mm.global_position + _drag_offset
			drag_moved.emit(self, mm.global_position)
			accept_event()


func _on_mouse_entered() -> void:
	if is_locked or _is_pressed or _is_dragging:
		return
	_play_scale_tween(Vector2(1.05, 1.05), 0.10)


func _on_mouse_exited() -> void:
	if is_locked or _is_pressed or _is_dragging:
		return
	_play_scale_tween(Vector2.ONE, 0.10)


func get_visual_global_center() -> Vector2:
	return global_position + size * 0.5


func settle_at_position(clamped_pos: Vector2) -> void:
	_home_position = clamped_pos
	_home_rotation_deg = randf_range(-10.0, 10.0)
	_kill_motion_tween()
	_motion_tween = create_tween()
	_motion_tween.set_parallel(true)
	_motion_tween.set_ease(Tween.EASE_OUT)
	_motion_tween.set_trans(Tween.TRANS_BACK)
	_motion_tween.tween_property(self, "position", _home_position, 0.18)
	_motion_tween.tween_property(self, "rotation_degrees", _home_rotation_deg, 0.18)
	_motion_tween.tween_property(self, "scale", Vector2.ONE, 0.16)


func bounce_back_home() -> void:
	_kill_motion_tween()
	_motion_tween = create_tween()
	_motion_tween.set_parallel(true)
	_motion_tween.set_ease(Tween.EASE_OUT)
	_motion_tween.set_trans(Tween.TRANS_BACK)
	_motion_tween.tween_property(self, "position", _home_position, 0.28)
	_motion_tween.tween_property(self, "rotation_degrees", _home_rotation_deg, 0.28)
	_motion_tween.tween_property(self, "scale", Vector2.ONE, 0.22)


## 拋物線飛入分類箱，完成後呼叫 on_landed 並銷毀自身。
func fly_to_bin(target_global_center: Vector2, on_landed: Callable) -> void:
	is_locked = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	move_to_front()
	_kill_motion_tween()

	var start_pos: Vector2 = global_position
	var end_pos: Vector2 = target_global_center - size * 0.5
	var arc_height: float = clampf(start_pos.distance_to(end_pos) * 0.35, 70.0, 180.0)
	var control_pos: Vector2 = (start_pos + end_pos) * 0.5 - Vector2(0.0, arc_height)
	var duration: float = clampf(start_pos.distance_to(end_pos) / 1150.0, 0.26, 0.44)

	_motion_tween = create_tween()
	_motion_tween.set_parallel(true)
	_motion_tween.tween_method(
		func(t: float) -> void:
			var inv: float = 1.0 - t
			global_position = (inv * inv) * start_pos + (2.0 * inv * t) * control_pos + (t * t) * end_pos,
		0.0,
		1.0,
		duration
	).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	_motion_tween.tween_property(self, "scale", Vector2(0.32, 0.32), duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_motion_tween.tween_property(self, "rotation_degrees", rotation_degrees + 18.0, duration)
	_motion_tween.tween_property(self, "modulate:a", 0.25, duration).set_ease(Tween.EASE_IN)
	_motion_tween.chain().tween_callback(func() -> void:
		if on_landed.is_valid():
			on_landed.call()
		queue_free()
	)


func _play_scale_tween(target_scale: Vector2, duration: float) -> void:
	_kill_motion_tween()
	_motion_tween = create_tween()
	_motion_tween.set_ease(Tween.EASE_OUT)
	_motion_tween.set_trans(Tween.TRANS_BACK)
	_motion_tween.tween_property(self, "scale", target_scale, duration)


func _kill_motion_tween() -> void:
	if _motion_tween != null and _motion_tween.is_valid():
		_motion_tween.kill()
