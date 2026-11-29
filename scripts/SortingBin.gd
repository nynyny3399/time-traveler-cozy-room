class_name SortingBin
extends PanelContainer

## 分類收納箱元件 (SortingBin)
## 支援拖曳懸停高亮、接收正確物品的 Q 彈回饋、與放錯物品的溫和輕晃（無失敗懲罰）。

@export var bin_id: String = "modern"
@export var bin_title: String = "日常收納箱"
@export var bin_subtitle: String = "現代日常小物"
@export var base_color: Color = Color(0.29, 0.44, 0.48, 0.95)
@export var highlight_color: Color = Color(0.39, 0.58, 0.62, 1.0)
@export var border_color: Color = Color(0.76, 0.87, 0.88, 0.9)

var _count: int = 0
var _target_count: int = 0
var _is_highlighted: bool = false

var _stylebox: StyleBoxFlat = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _count_label: Label = null
var _feedback_tween: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build_ui()
	_refresh_labels()


func _build_ui() -> void:
	_stylebox = StyleBoxFlat.new()
	_stylebox.bg_color = base_color
	_stylebox.border_width_left = 3
	_stylebox.border_width_top = 3
	_stylebox.border_width_right = 3
	_stylebox.border_width_bottom = 3
	_stylebox.border_color = border_color
	_stylebox.corner_radius_top_left = 14
	_stylebox.corner_radius_top_right = 14
	_stylebox.corner_radius_bottom_right = 14
	_stylebox.corner_radius_bottom_left = 14
	_stylebox.content_margin_left = 16.0
	_stylebox.content_margin_right = 16.0
	_stylebox.content_margin_top = 12.0
	_stylebox.content_margin_bottom = 12.0
	add_theme_stylebox_override("panel", _stylebox)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 4)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 20)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_size_override("font_size", 13)
	_subtitle_label.modulate = Color(0.92, 0.92, 0.92, 0.85)
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_subtitle_label)

	_count_label = Label.new()
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_label.add_theme_font_size_override("font_size", 15)
	_count_label.modulate = Color(1.0, 0.96, 0.82, 1.0)
	_count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_count_label)


func configure(
	id: String,
	title: String,
	subtitle: String,
	bg_col: Color,
	hl_col: Color,
	bdr_col: Color
) -> void:
	bin_id = id
	bin_title = title
	bin_subtitle = subtitle
	base_color = bg_col
	highlight_color = hl_col
	border_color = bdr_col
	if _stylebox != null:
		_stylebox.bg_color = base_color
		_stylebox.border_color = border_color
	_refresh_labels()


func reset_count(target_total: int) -> void:
	_count = 0
	_target_count = target_total
	_refresh_labels()


func accepts_item(item: ItemData) -> bool:
	if item == null:
		return false
	var era_key: String = item.era.strip_edges().to_lower()
	if bin_id == "modern":
		return era_key == "modern"
	return era_key != "modern"


func contains_global_point(global_pt: Vector2) -> bool:
	return get_global_rect().has_point(global_pt)


func get_drop_global_center() -> Vector2:
	var rect: Rect2 = get_global_rect()
	return rect.position + rect.size * 0.5


func set_highlighted(active: bool) -> void:
	if _is_highlighted == active:
		return
	_is_highlighted = active
	if _stylebox != null:
		_stylebox.bg_color = highlight_color if active else base_color
	pivot_offset = size * 0.5
	var tween: Tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "scale", Vector2(1.04, 1.04) if active else Vector2.ONE, 0.12)


func record_accepted_item() -> void:
	_count += 1
	_refresh_labels()
	_play_accept_tween()


func play_reject_feedback() -> void:
	_kill_feedback_tween()
	pivot_offset = size * 0.5
	_feedback_tween = create_tween()
	_feedback_tween.set_ease(Tween.EASE_OUT)
	_feedback_tween.set_trans(Tween.TRANS_SINE)
	_feedback_tween.tween_property(self, "rotation_degrees", -2.5, 0.05)
	_feedback_tween.tween_property(self, "rotation_degrees", 2.5, 0.08)
	_feedback_tween.tween_property(self, "rotation_degrees", 0.0, 0.06)


func _play_accept_tween() -> void:
	_kill_feedback_tween()
	pivot_offset = size * 0.5
	_feedback_tween = create_tween()
	_feedback_tween.set_ease(Tween.EASE_OUT)
	_feedback_tween.set_trans(Tween.TRANS_BACK)
	_feedback_tween.tween_property(self, "scale", Vector2(1.09, 0.91), 0.08)
	_feedback_tween.tween_property(self, "scale", Vector2(0.97, 1.04), 0.10)
	_feedback_tween.tween_property(self, "scale", Vector2.ONE, 0.12)


func _kill_feedback_tween() -> void:
	if _feedback_tween != null and _feedback_tween.is_valid():
		_feedback_tween.kill()


func _refresh_labels() -> void:
	if _title_label != null:
		_title_label.text = bin_title
	if _subtitle_label != null:
		_subtitle_label.text = bin_subtitle
	if _count_label != null:
		_count_label.text = "已收納：%d / %d" % [_count, _target_count]
