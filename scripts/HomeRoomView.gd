class_name HomeRoomView
extends Control

## 自宅房間場景 (HomeRoomView)
## 呈現：
## - 2 面牆娃娃屋視角（Isometric 雙牆切面：左牆／右牆／菱形地板）3 時代換皮預覽
## - 6 個固定軟裝錨點（對應 ROOM_ASSET_SPEC.md §5），支援已解鎖款式即時切換
## - 時空旅人小人待機佔位（含柔和呼吸 Tween 動效，最小化時自動暫停省電）
## - 多個整理熱區入口：自宅書桌區、自宅床邊區、飛出國行李箱

signal background_drag_input(event: InputEvent)
signal suitcase_clicked()
signal sorting_zone_clicked(zone_id: String)
signal travel_dispatch_requested()
signal travel_recall_requested()

# 6 錨點相對比例（對應 2 面牆娃娃屋 1280x720 座標系）
const ANCHOR_LAYOUTS: Array[Dictionary] = [
	{
		"id": "floor_center_rug",
		"label": "中央地毯",
		"rect": Rect2(0.36, 0.67, 0.28, 0.16),
		"behind_traveler": true,
	},
	{
		"id": "wall_left_frame",
		"label": "左牆掛畫",
		"rect": Rect2(0.21, 0.24, 0.12, 0.21),
		"behind_traveler": false,
	},
	{
		"id": "window_sill",
		"label": "窗台擺件",
		"rect": Rect2(0.34, 0.38, 0.13, 0.10),
		"behind_traveler": false,
	},
	{
		"id": "back_cabinet_top",
		"label": "牆角矮櫃",
		"rect": Rect2(0.51, 0.44, 0.13, 0.18),
		"behind_traveler": false,
	},
	{
		"id": "wall_right_shelf",
		"label": "右牆層架",
		"rect": Rect2(0.66, 0.25, 0.13, 0.22),
		"behind_traveler": false,
	},
	{
		"id": "floor_left_corner",
		"label": "地板左角",
		"rect": Rect2(0.22, 0.56, 0.12, 0.20),
		"behind_traveler": false,
	},
]

# 自宅局部 Zoom-in 整理熱區（飛出國行李箱沿用既有 _suitcase_hint）
const SORTING_HOTSPOTS: Array[Dictionary] = [
	{
		"id": "desk",
		"label": "書桌一區\n(點擊整理)",
		"material": "wood_ceramic",
		"rect": Rect2(0.34, 0.51, 0.13, 0.13),
		"color": Color(0.58, 0.44, 0.30, 0.92),
	},
	{
		"id": "bedside",
		"label": "床邊一區\n(點擊整理)",
		"material": "fabric",
		"rect": Rect2(0.66, 0.52, 0.13, 0.13),
		"color": Color(0.42, 0.48, 0.62, 0.92),
	},
]

const ERA_PALETTES: Dictionary = {
	"ancient": {
		"label": "古風窗景 (江戶 / 羅馬 佔位)",
		"backdrop": Color(0.18, 0.16, 0.14, 1.0),
		"wall_left": Color(0.92, 0.87, 0.76, 1.0),
		"wall_right": Color(0.84, 0.78, 0.66, 1.0),
		"floor": Color(0.56, 0.42, 0.30, 1.0),
		"shell": Color(0.36, 0.25, 0.18, 1.0),
		"window": Color(0.28, 0.38, 0.34, 1.0),
	},
	"retro": {
		"label": "復古窗景 (歐洲雨夜 佔位)",
		"backdrop": Color(0.16, 0.15, 0.17, 1.0),
		"wall_left": Color(0.95, 0.90, 0.82, 1.0),
		"wall_right": Color(0.87, 0.80, 0.71, 1.0),
		"floor": Color(0.68, 0.52, 0.39, 1.0),
		"shell": Color(0.49, 0.36, 0.27, 1.0),
		"window": Color(0.22, 0.29, 0.44, 1.0),
	},
	"future": {
		"label": "未來窗景 (霓虹雨夜 佔位)",
		"backdrop": Color(0.08, 0.09, 0.14, 1.0),
		"wall_left": Color(0.24, 0.25, 0.35, 1.0),
		"wall_right": Color(0.19, 0.20, 0.30, 1.0),
		"floor": Color(0.18, 0.20, 0.28, 1.0),
		"shell": Color(0.32, 0.52, 0.68, 1.0),
		"window": Color(0.16, 0.14, 0.34, 1.0),
	},
}

@onready var _wall_bg: ColorRect = $WallBg
@onready var _floor_bg: ColorRect = $FloorBg
@onready var _baseboard: ColorRect = $Baseboard
@onready var _time_window: PanelContainer = $TimeWindowPlaceholder
@onready var _window_label: Label = $TimeWindowPlaceholder/WindowLabel
@onready var _legacy_left: PanelContainer = %DecorAnchorLeft
@onready var _legacy_right: PanelContainer = %DecorAnchorRight
@onready var _traveler_box: PanelContainer = %TravelerPlaceholder
@onready var _suitcase_hint: PanelContainer = %SuitcasePlaceholder

var _anchor_nodes: Dictionary = {} # anchor_id -> PanelContainer
var _hotspot_nodes: Dictionary = {} # zone_id -> PanelContainer
var _hotspot_labels: Dictionary = {} # zone_id -> Label
var _era_bar: PanelContainer = null
var _era_buttons: Dictionary = {} # era -> Button
var _current_palette: Dictionary = ERA_PALETTES["retro"]
var _is_mini_mode: bool = false
var _idle_tween: Tween = null
var _travel_state: String = "idle"
var _travel_remaining_sec: int = 0
var _ticket_current: int = 0
var _ticket_required: int = 2


func _ready() -> void:
	gui_input.connect(_on_background_gui_input)
	resized.connect(queue_redraw)

	# 隱藏舊版 3 面牆／平面背景與 M1 雙錨點佔位，改由 2 面牆娃娃屋 _draw() 與 6 錨點接管
	if _wall_bg != null:
		_wall_bg.visible = false
	if _floor_bg != null:
		_floor_bg.visible = false
	if _baseboard != null:
		_baseboard.visible = false
	if _legacy_left != null:
		_legacy_left.visible = false
	if _legacy_right != null:
		_legacy_right.visible = false

	# 將窗戶佔位對齊至 2 面牆娃娃屋左牆
	if _time_window != null:
		_time_window.anchor_left = 0.34
		_time_window.anchor_top = 0.16
		_time_window.anchor_right = 0.47
		_time_window.anchor_bottom = 0.37

	# 調整旅人與飛出國行李箱位置以貼合 2 面牆菱形地板
	if _traveler_box != null:
		_traveler_box.anchor_left = 0.45
		_traveler_box.anchor_top = 0.54
		_traveler_box.anchor_right = 0.55
		_traveler_box.anchor_bottom = 0.78
		_traveler_box.resized.connect(_update_traveler_pivot)

	if _suitcase_hint != null:
		_suitcase_hint.anchor_left = 0.72
		_suitcase_hint.anchor_top = 0.74
		_suitcase_hint.anchor_right = 0.92
		_suitcase_hint.anchor_bottom = 0.88
		_suitcase_hint.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var suitcase_label: Label = _suitcase_hint.get_node_or_null("SuitcaseLabel") as Label
		if suitcase_label != null:
			suitcase_label.text = "飛出國行李箱 (點我整理)"

	_setup_interactive_placeholder(_traveler_box, "fabric")
	_setup_interactive_placeholder(_suitcase_hint, "plastic")

	_build_six_decor_anchors()
	_build_sorting_hotspots()
	_build_era_toolbar()

	EventBus.decor_unlocked.connect(_on_decor_state_changed)
	EventBus.decor_equipped.connect(_on_decor_equipped)
	EventBus.era_skin_changed.connect(_apply_era_skin)
	EventBus.save_reset.connect(_refresh_all)
	EventBus.window_mode_changed.connect(_on_window_mode_changed)
	EventBus.travel_state_changed.connect(_on_travel_state_changed)
	EventBus.travel_ticket_changed.connect(_on_travel_ticket_changed)
	EventBus.home_zone_state_changed.connect(_on_home_zone_state_changed)

	_refresh_all()
	_refresh_travel_visuals()
	call_deferred("_start_traveler_idle_tween")


func _notification(what: int) -> void:
	# 掛機省電：視窗最小化時暫停旅人呼吸動畫，恢復時繼續
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED:
			_set_idle_tween_paused(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_MINIMIZED:
			_set_idle_tween_paused(false)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 1.0 or h <= 1.0:
		return

	var backdrop_col: Color = _current_palette.get("backdrop", Color(0.16, 0.15, 0.17, 1.0)) as Color
	var wall_left_col: Color = _current_palette.get("wall_left", Color(0.95, 0.90, 0.82, 1.0)) as Color
	var wall_right_col: Color = _current_palette.get("wall_right", Color(0.87, 0.80, 0.71, 1.0)) as Color
	var floor_col: Color = _current_palette.get("floor", Color(0.68, 0.52, 0.39, 1.0)) as Color
	var shell_col: Color = _current_palette.get("shell", Color(0.49, 0.36, 0.27, 1.0)) as Color

	# 桌面留白底色
	draw_rect(Rect2(Vector2.ZERO, size), backdrop_col, true)

	# 2 面牆娃娃屋幾何頂點（等角切面）
	var top_corner: Vector2 = Vector2(w * 0.50, h * 0.10)
	var mid_corner: Vector2 = Vector2(w * 0.50, h * 0.56)
	var left_top: Vector2 = Vector2(w * 0.16, h * 0.24)
	var left_bot: Vector2 = Vector2(w * 0.16, h * 0.70)
	var right_top: Vector2 = Vector2(w * 0.84, h * 0.24)
	var right_bot: Vector2 = Vector2(w * 0.84, h * 0.70)
	var front_bot: Vector2 = Vector2(w * 0.50, h * 0.92)
	var thickness: Vector2 = Vector2(0.0, h * 0.045)

	# 底座立體厚度（娃娃屋盒體感）
	var left_base: PackedVector2Array = PackedVector2Array([left_bot, front_bot, front_bot + thickness, left_bot + thickness])
	var right_base: PackedVector2Array = PackedVector2Array([right_bot, front_bot, front_bot + thickness, right_bot + thickness])
	draw_colored_polygon(left_base, shell_col.darkened(0.22))
	draw_colored_polygon(right_base, shell_col.darkened(0.36))

	# 左牆、右牆、菱形地板
	var left_wall: PackedVector2Array = PackedVector2Array([left_top, top_corner, mid_corner, left_bot])
	var right_wall: PackedVector2Array = PackedVector2Array([top_corner, right_top, right_bot, mid_corner])
	var floor_poly: PackedVector2Array = PackedVector2Array([mid_corner, right_bot, front_bot, left_bot])
	draw_colored_polygon(left_wall, wall_left_col)
	draw_colored_polygon(right_wall, wall_right_col)
	draw_colored_polygon(floor_poly, floor_col)

	# 牆角與外框線（手繪娃娃屋輪廓佔位）
	var line_col: Color = shell_col.darkened(0.15)
	draw_line(top_corner, mid_corner, line_col, 3.0, true)
	draw_line(mid_corner, left_bot, line_col, 3.0, true)
	draw_line(mid_corner, right_bot, line_col, 3.0, true)
	draw_polyline(PackedVector2Array([left_top, top_corner, right_top, right_bot, front_bot, left_bot, left_top]), shell_col, 4.0, true)


func _build_sorting_hotspots() -> void:
	for cfg: Dictionary in SORTING_HOTSPOTS:
		var zone_id: String = String(cfg["id"])
		var label_text: String = String(cfg["label"])
		var mat_type: String = String(cfg["material"])
		var rect: Rect2 = cfg["rect"] as Rect2
		var base_col: Color = cfg["color"] as Color

		var panel: PanelContainer = PanelContainer.new()
		panel.name = "Hotspot_%s" % zone_id
		panel.anchor_left = rect.position.x
		panel.anchor_top = rect.position.y
		panel.anchor_right = rect.position.x + rect.size.x
		panel.anchor_bottom = rect.position.y + rect.size.y
		panel.offset_left = 0.0
		panel.offset_top = 0.0
		panel.offset_right = 0.0
		panel.offset_bottom = 0.0
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = base_col
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		style.border_color = Color(0.98, 0.88, 0.56, 0.92)
		style.corner_radius_top_left = 10
		style.corner_radius_top_right = 10
		style.corner_radius_bottom_right = 10
		style.corner_radius_bottom_left = 10
		panel.add_theme_stylebox_override("panel", style)

		var lbl: Label = Label.new()
		lbl.text = label_text
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(lbl)

		panel.gui_input.connect(_on_hotspot_gui_input.bind(zone_id, mat_type, panel))
		add_child(panel)
		if _suitcase_hint != null:
			move_child(panel, _suitcase_hint.get_index())
		_hotspot_nodes[zone_id] = panel
		_hotspot_labels[zone_id] = lbl


func _on_hotspot_gui_input(event: InputEvent, zone_id: String, material_type: String, panel: PanelContainer) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			AudioManager.play_sfx_by_material(material_type)
			_play_bounce_tween(panel)
			sorting_zone_clicked.emit(zone_id)
			accept_event()


func _build_six_decor_anchors() -> void:
	var traveler_index: int = _traveler_box.get_index() if _traveler_box != null else get_child_count()

	for cfg: Dictionary in ANCHOR_LAYOUTS:
		var anchor_id: String = String(cfg["id"])
		var rect: Rect2 = cfg["rect"] as Rect2
		var behind_traveler: bool = bool(cfg["behind_traveler"])

		var panel: PanelContainer = PanelContainer.new()
		panel.name = "Anchor_%s" % anchor_id
		panel.anchor_left = rect.position.x
		panel.anchor_top = rect.position.y
		panel.anchor_right = rect.position.x + rect.size.x
		panel.anchor_bottom = rect.position.y + rect.size.y
		panel.offset_left = 0.0
		panel.offset_top = 0.0
		panel.offset_right = 0.0
		panel.offset_bottom = 0.0
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		panel.gui_input.connect(_on_anchor_gui_input.bind(anchor_id, panel))

		add_child(panel)
		if behind_traveler:
			move_child(panel, traveler_index)
			traveler_index += 1
		else:
			# 確保行李箱維持在最前景
			if _suitcase_hint != null:
				move_child(panel, _suitcase_hint.get_index())

		_anchor_nodes[anchor_id] = panel


func _build_era_toolbar() -> void:
	_era_bar = PanelContainer.new()
	_era_bar.name = "EraToolbar"
	_era_bar.anchor_left = 0.0
	_era_bar.anchor_top = 0.0
	_era_bar.anchor_right = 0.0
	_era_bar.anchor_bottom = 0.0
	_era_bar.offset_left = 14.0
	_era_bar.offset_top = 12.0
	_era_bar.offset_right = 340.0
	_era_bar.offset_bottom = 52.0

	var bar_style: StyleBoxFlat = StyleBoxFlat.new()
	bar_style.bg_color = Color(0.15, 0.13, 0.12, 0.84)
	bar_style.corner_radius_top_left = 8
	bar_style.corner_radius_top_right = 8
	bar_style.corner_radius_bottom_right = 8
	bar_style.corner_radius_bottom_left = 8
	bar_style.content_margin_left = 10.0
	bar_style.content_margin_right = 10.0
	bar_style.content_margin_top = 4.0
	bar_style.content_margin_bottom = 4.0
	_era_bar.add_theme_stylebox_override("panel", bar_style)
	add_child(_era_bar)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	_era_bar.add_child(hbox)

	var lbl: Label = Label.new()
	lbl.text = "時代皮:"
	lbl.add_theme_font_size_override("font_size", 13)
	hbox.add_child(lbl)

	var eras: Array[Dictionary] = [
		{"id": "ancient", "label": "古風"},
		{"id": "retro", "label": "復古"},
		{"id": "future", "label": "未來"},
	]
	for e: Dictionary in eras:
		var era_id: String = String(e["id"])
		var btn: Button = Button.new()
		btn.text = String(e["label"])
		btn.toggle_mode = true
		btn.pressed.connect(func() -> void: SaveManager.set_era_skin(era_id))
		hbox.add_child(btn)
		_era_buttons[era_id] = btn


func _refresh_all() -> void:
	_apply_era_skin(SaveManager.get_current_era_skin())
	for anchor_id: String in _anchor_nodes.keys():
		_refresh_anchor_visual(anchor_id)


func _apply_era_skin(era: String) -> void:
	var palette: Dictionary = ERA_PALETTES.get(era, ERA_PALETTES["retro"]) as Dictionary
	_current_palette = palette
	queue_redraw()
	if _window_label != null:
		_window_label.text = "時空窗景\n(%s)" % String(palette["label"])
	if _time_window != null:
		var win_style: StyleBoxFlat = _time_window.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		if win_style != null:
			win_style.bg_color = palette["window"] as Color
			_time_window.add_theme_stylebox_override("panel", win_style)

	for era_id: String in _era_buttons.keys():
		var btn: Button = _era_buttons[era_id] as Button
		btn.set_pressed_no_signal(era_id == era)


func _refresh_anchor_visual(anchor_id: String) -> void:
	if not _anchor_nodes.has(anchor_id):
		return
	var panel: PanelContainer = _anchor_nodes[anchor_id] as PanelContainer
	for child: Node in panel.get_children():
		child.queue_free()

	var decor: DecorData = SaveManager.get_equipped_decor(anchor_id)
	var unlocked_list: Array[DecorData] = SaveManager.get_unlocked_decor_for_anchor(anchor_id)
	var can_switch: bool = unlocked_list.size() > 1

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.20, 0.17, 0.15, 0.28)
	style.border_width_left = 2 if can_switch else 1
	style.border_width_top = 2 if can_switch else 1
	style.border_width_right = 2 if can_switch else 1
	style.border_width_bottom = 2 if can_switch else 1
	style.border_color = Color(0.98, 0.85, 0.45, 0.95) if can_switch else Color(0.85, 0.80, 0.72, 0.45)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_right = 10
	style.corner_radius_bottom_left = 10
	panel.add_theme_stylebox_override("panel", style)

	var tex: Texture2D = decor.load_icon() if decor != null else null
	if tex != null:
		var tr: TextureRect = TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(tr)
	else:
		var fallback: Label = Label.new()
		fallback.text = decor.display_name if decor != null else anchor_id
		fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fallback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fallback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(fallback)

	if can_switch and not _is_mini_mode:
		var badge: Label = Label.new()
		badge.text = "↻ 點擊換款 (%d)" % unlocked_list.size()
		badge.add_theme_font_size_override("font_size", 11)
		badge.modulate = Color(1.0, 0.92, 0.55, 0.95)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(badge)

	var tip_name: String = decor.display_name if decor != null else anchor_id
	panel.tooltip_text = "%s（點擊切換款式）" % tip_name if can_switch else tip_name


func _on_anchor_gui_input(event: InputEvent, anchor_id: String, panel: PanelContainer) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var decor: DecorData = SaveManager.get_equipped_decor(anchor_id)
			if not _is_mini_mode and SaveManager.get_unlocked_decor_for_anchor(anchor_id).size() > 1:
				decor = SaveManager.cycle_decor_for_anchor(anchor_id)
			var mat: String = decor.material_type if decor != null else "wood_ceramic"
			AudioManager.play_sfx_by_material(mat)
			_play_bounce_tween(panel)
			accept_event()


func _on_decor_state_changed(_decor_id: String) -> void:
	for anchor_id: String in _anchor_nodes.keys():
		_refresh_anchor_visual(anchor_id)


func _on_decor_equipped(anchor_id: String, _decor_id: String) -> void:
	_refresh_anchor_visual(anchor_id)


func _on_window_mode_changed(is_mini: bool) -> void:
	_is_mini_mode = is_mini
	if _era_bar != null:
		_era_bar.visible = not is_mini
	for anchor_id: String in _anchor_nodes.keys():
		_refresh_anchor_visual(anchor_id)


func _update_traveler_pivot() -> void:
	if _traveler_box != null:
		_traveler_box.pivot_offset = Vector2(_traveler_box.size.x * 0.5, _traveler_box.size.y)


func _on_background_gui_input(event: InputEvent) -> void:
	background_drag_input.emit(event)


func _setup_interactive_placeholder(node: Control, material_type: String) -> void:
	if node == null:
		return
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.gui_input.connect(_on_placeholder_clicked.bind(node, material_type))


func _on_travel_state_changed(state: String, _destination_id: String, _target_era: String, remaining_sec: int) -> void:
	_travel_state = state
	_travel_remaining_sec = remaining_sec
	_refresh_travel_visuals()


func _on_travel_ticket_changed(current: int, required: int) -> void:
	_ticket_current = current
	_ticket_required = required
	_refresh_travel_visuals()


func _on_home_zone_state_changed(zone_id: String, is_ready: bool) -> void:
	if not _hotspot_nodes.has(zone_id):
		return
	var panel: PanelContainer = _hotspot_nodes[zone_id] as PanelContainer
	var lbl: Label = _hotspot_labels.get(zone_id, null) as Label
	var base_title: String = "書桌一區" if zone_id == "desk" else "床邊一區"
	if lbl != null:
		lbl.text = "%s\n✨ 有點亂了" % base_title if is_ready else "%s\n清爽中 (可重整)" % base_title
	var style: StyleBoxFlat = panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	if style != null:
		style.border_color = Color(0.98, 0.88, 0.56, 0.96) if is_ready else Color(0.80, 0.80, 0.78, 0.45)
		style.border_width_left = 2 if is_ready else 1
		style.border_width_top = 2 if is_ready else 1
		style.border_width_right = 2 if is_ready else 1
		style.border_width_bottom = 2 if is_ready else 1
		panel.add_theme_stylebox_override("panel", style)


func _refresh_travel_visuals() -> void:
	var traveler_label: Label = _traveler_box.get_node_or_null("TravelerLabel") as Label if _traveler_box != null else null
	var suitcase_label: Label = _suitcase_hint.get_node_or_null("SuitcaseLabel") as Label if _suitcase_hint != null else null

	if _travel_state == "traveling":
		var mins: int = int(_travel_remaining_sec / 60.0)
		var secs: int = _travel_remaining_sec % 60
		if traveler_label != null:
			traveler_label.text = "✈️ 出國掃貨中\n%02d:%02d\n(點我立刻回來)" % [mins, secs]
		if suitcase_label != null:
			suitcase_label.text = "✈️ 旅人掃貨中 (點我立刻回來)"
	elif _travel_state == "suitcase_ready":
		if traveler_label != null:
			traveler_label.text = "時空旅人\n(滿載而歸!)"
		if suitcase_label != null:
			suitcase_label.text = "🎁 戰利品爆滿！(點我開箱)"
	else:
		if traveler_label != null:
			traveler_label.text = "時空旅人\n(待機中)"
		if suitcase_label != null:
			if _ticket_current >= _ticket_required:
				suitcase_label.text = "✈️ 機票集滿！(選願望景點)"
			else:
				suitcase_label.text = "✈️ 機票 %d/%d (收自宅集滿)" % [_ticket_current, _ticket_required]


func _on_placeholder_clicked(event: InputEvent, node: Control, material_type: String) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			AudioManager.play_sfx_by_material(material_type)
			_play_bounce_tween(node)
			if node == _traveler_box and _travel_state == "traveling":
				travel_recall_requested.emit()
			elif node == _suitcase_hint:
				suitcase_clicked.emit()
				if _travel_state == "suitcase_ready":
					sorting_zone_clicked.emit("travel_suitcase")
				elif _travel_state == "traveling":
					travel_recall_requested.emit()
				else:
					travel_dispatch_requested.emit()


func _play_bounce_tween(node: Control) -> void:
	if node == null:
		return
	node.pivot_offset = node.size * 0.5
	var tween: Tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(node, "scale", Vector2(1.08, 0.92), 0.08)
	tween.tween_property(node, "scale", Vector2(0.96, 1.05), 0.10)
	tween.tween_property(node, "scale", Vector2.ONE, 0.12)


func _set_idle_tween_paused(paused: bool) -> void:
	if _idle_tween == null or not _idle_tween.is_valid():
		return
	if paused:
		_idle_tween.pause()
	else:
		_idle_tween.play()


func _start_traveler_idle_tween() -> void:
	if _traveler_box == null:
		return
	if _idle_tween != null and _idle_tween.is_valid():
		_idle_tween.kill()
	_traveler_box.pivot_offset = Vector2(_traveler_box.size.x * 0.5, _traveler_box.size.y)
	_idle_tween = create_tween()
	_idle_tween.set_loops()
	_idle_tween.set_ease(Tween.EASE_IN_OUT)
	_idle_tween.set_trans(Tween.TRANS_SINE)
	_idle_tween.tween_property(_traveler_box, "scale", Vector2(1.03, 0.96), 1.3)
	_idle_tween.tween_property(_traveler_box, "scale", Vector2(0.98, 1.03), 1.3)
