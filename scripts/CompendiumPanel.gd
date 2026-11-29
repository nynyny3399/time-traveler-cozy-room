class_name CompendiumPanel
extends ColorRect

## 圖鑑與成套收藏面板 (CompendiumPanel)
## 提供：
## - 物品圖鑑分頁：顯示收錄狀態、購物狂藉口文案、一鍵試聽該物品材質 ASMR 音效
## - 成套收藏分頁：顯示 3 組套組進度、解鎖軟裝與環境音軌獎勵、一鍵套用已解鎖軟裝
## - 兩段式防誤觸「重置存檔 (user://save.json)」按鈕

signal close_requested()

const MATERIAL_LABELS: Dictionary = {
	"paper": "紙張",
	"plastic": "塑膠",
	"metal": "金屬",
	"glass": "玻璃",
	"fabric": "布料",
	"wood_ceramic": "木/陶",
}

const ERA_LABELS: Dictionary = {
	"modern": "現代日常",
	"ancient": "古風時代",
	"retro": "復古時代",
	"future": "未來時代",
	"cross": "跨時代",
}

var _title_label: Label = null
var _items_tab_btn: Button = null
var _sets_tab_btn: Button = null
var _items_scroll: ScrollContainer = null
var _items_grid: GridContainer = null
var _sets_scroll: ScrollContainer = null
var _sets_vbox: VBoxContainer = null
var _reset_btn: Button = null
var _status_label: Label = null
var _confirm_reset_pending: bool = false


func _ready() -> void:
	color = Color(0.06, 0.05, 0.05, 0.72)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

	EventBus.compendium_unlocked.connect(_on_progress_updated)
	EventBus.set_unlocked.connect(_on_progress_updated)
	EventBus.decor_equipped.connect(_on_decor_equipped)
	EventBus.save_reset.connect(_on_save_reset)

	refresh()


func _build_ui() -> void:
	var outer_margin: MarginContainer = MarginContainer.new()
	outer_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 64)
	outer_margin.add_theme_constant_override("margin_right", 64)
	outer_margin.add_theme_constant_override("margin_top", 36)
	outer_margin.add_theme_constant_override("margin_bottom", 36)
	add_child(outer_margin)

	var card: PanelContainer = PanelContainer.new()
	var card_style: StyleBoxFlat = StyleBoxFlat.new()
	card_style.bg_color = Color(0.17, 0.14, 0.13, 0.98)
	card_style.border_width_left = 2
	card_style.border_width_top = 2
	card_style.border_width_right = 2
	card_style.border_width_bottom = 2
	card_style.border_color = Color(0.76, 0.64, 0.46, 0.85)
	card_style.corner_radius_top_left = 14
	card_style.corner_radius_top_right = 14
	card_style.corner_radius_bottom_right = 14
	card_style.corner_radius_bottom_left = 14
	card_style.content_margin_left = 20.0
	card_style.content_margin_right = 20.0
	card_style.content_margin_top = 16.0
	card_style.content_margin_bottom = 16.0
	card.add_theme_stylebox_override("panel", card_style)
	outer_margin.add_child(card)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 12)
	card.add_child(root_vbox)

	# 頂部標題與關閉
	var header_row: HBoxContainer = HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 10)
	root_vbox.add_child(header_row)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override("font_size", 22)
	header_row.add_child(_title_label)

	_items_tab_btn = Button.new()
	_items_tab_btn.text = "物品圖鑑"
	_items_tab_btn.toggle_mode = true
	_items_tab_btn.button_pressed = true
	_items_tab_btn.pressed.connect(func() -> void: _switch_tab(true))
	header_row.add_child(_items_tab_btn)

	_sets_tab_btn = Button.new()
	_sets_tab_btn.text = "成套收藏"
	_sets_tab_btn.toggle_mode = true
	_sets_tab_btn.pressed.connect(func() -> void: _switch_tab(false))
	header_row.add_child(_sets_tab_btn)

	var close_btn: Button = Button.new()
	close_btn.text = "關閉"
	close_btn.pressed.connect(func() -> void: close_requested.emit())
	header_row.add_child(close_btn)

	root_vbox.add_child(HSeparator.new())

	# 分頁 1：物品圖鑑
	_items_scroll = ScrollContainer.new()
	_items_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_items_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vbox.add_child(_items_scroll)

	_items_grid = GridContainer.new()
	_items_grid.columns = 2
	_items_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items_grid.add_theme_constant_override("h_separation", 12)
	_items_grid.add_theme_constant_override("v_separation", 12)
	_items_scroll.add_child(_items_grid)

	# 分頁 2：成套收藏
	_sets_scroll = ScrollContainer.new()
	_sets_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sets_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_sets_scroll.visible = false
	root_vbox.add_child(_sets_scroll)

	_sets_vbox = VBoxContainer.new()
	_sets_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sets_vbox.add_theme_constant_override("separation", 12)
	_sets_scroll.add_child(_sets_vbox)

	root_vbox.add_child(HSeparator.new())

	# 底部列：狀態與重置存檔
	var footer_row: HBoxContainer = HBoxContainer.new()
	footer_row.add_theme_constant_override("separation", 12)
	root_vbox.add_child(footer_row)

	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.modulate = Color(0.85, 0.82, 0.76, 0.9)
	_status_label.text = "存檔位置：user://save.json（整理進箱自動儲存）"
	footer_row.add_child(_status_label)

	_reset_btn = Button.new()
	_reset_btn.text = "重置存檔 (測試用)"
	_reset_btn.pressed.connect(_on_reset_button_pressed)
	footer_row.add_child(_reset_btn)


func _switch_tab(show_items: bool) -> void:
	_items_tab_btn.set_pressed_no_signal(show_items)
	_sets_tab_btn.set_pressed_no_signal(not show_items)
	_items_scroll.visible = show_items
	_sets_scroll.visible = not show_items


func refresh() -> void:
	var collected: int = SaveManager.get_collected_count()
	var total: int = SaveManager.get_total_item_count()
	_title_label.text = "時空買手圖鑑  (%d / %d)" % [collected, total]
	_rebuild_items_grid()
	_rebuild_sets_list()


func _rebuild_items_grid() -> void:
	for child: Node in _items_grid.get_children():
		child.queue_free()

	for item: ItemData in SaveManager.get_all_items():
		var unlocked: bool = SaveManager.is_item_collected(item.id)
		_items_grid.add_child(_create_item_card(item, unlocked))


func _create_item_card(item: ItemData, unlocked: bool) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.24, 0.21, 0.19, 0.95) if unlocked else Color(0.14, 0.12, 0.12, 0.85)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	if unlocked and item.is_rare:
		style.border_color = Color(0.95, 0.80, 0.42, 0.95)
	elif unlocked:
		style.border_color = Color(0.55, 0.48, 0.40, 0.8)
	else:
		style.border_color = Color(0.30, 0.27, 0.25, 0.6)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_right = 10
	style.corner_radius_bottom_left = 10
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	card.add_theme_stylebox_override("panel", style)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	card.add_child(hbox)

	# 左側縮圖
	var icon_box: PanelContainer = PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(72, 72)
	var icon_style: StyleBoxFlat = StyleBoxFlat.new()
	icon_style.bg_color = Color(0.18, 0.15, 0.14, 1.0)
	icon_style.corner_radius_top_left = 8
	icon_style.corner_radius_top_right = 8
	icon_style.corner_radius_bottom_right = 8
	icon_style.corner_radius_bottom_left = 8
	icon_box.add_theme_stylebox_override("panel", icon_style)
	hbox.add_child(icon_box)

	if unlocked:
		var tex: Texture2D = item.load_icon()
		if tex != null:
			var tr: TextureRect = TextureRect.new()
			tr.texture = tex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_box.add_child(tr)
		else:
			var lbl: Label = Label.new()
			lbl.text = item.display_name
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			icon_box.add_child(lbl)
	else:
		var q_lbl: Label = Label.new()
		q_lbl.text = "?"
		q_lbl.add_theme_font_size_override("font_size", 28)
		q_lbl.modulate = Color(0.55, 0.52, 0.48, 0.7)
		q_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		icon_box.add_child(q_lbl)

	# 右側文字與試聽按鈕
	var info_vbox: VBoxContainer = VBoxContainer.new()
	info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vbox.add_theme_constant_override("separation", 4)
	hbox.add_child(info_vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	info_vbox.add_child(top_row)

	var name_lbl: Label = Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 16)
	if unlocked:
		var rare_tag: String = " ★" if item.is_rare else ""
		name_lbl.text = "%s%s" % [item.display_name, rare_tag]
	else:
		name_lbl.text = "？？？"
		name_lbl.modulate = Color(0.6, 0.58, 0.55, 0.8)
	top_row.add_child(name_lbl)

	var meta_lbl: Label = Label.new()
	meta_lbl.add_theme_font_size_override("font_size", 12)
	meta_lbl.modulate = Color(0.84, 0.78, 0.68, 0.85)
	var era_text: String = String(ERA_LABELS.get(item.era, item.era))
	var mat_text: String = String(MATERIAL_LABELS.get(item.material_type, item.material_type))
	meta_lbl.text = "%s · %s" % [era_text, mat_text]
	top_row.add_child(meta_lbl)

	var excuse_lbl: Label = Label.new()
	excuse_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	excuse_lbl.add_theme_font_size_override("font_size", 13)
	if unlocked:
		excuse_lbl.text = "「%s」" % item.excuse_text
		excuse_lbl.modulate = Color(0.95, 0.91, 0.84, 0.95)
	else:
		excuse_lbl.text = "整理門口行李箱即可收錄這件物品。"
		excuse_lbl.modulate = Color(0.58, 0.55, 0.52, 0.75)
	info_vbox.add_child(excuse_lbl)

	if unlocked:
		var preview_btn: Button = Button.new()
		preview_btn.text = "試聽 %s ASMR" % mat_text
		preview_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		preview_btn.pressed.connect(_on_preview_sfx_pressed.bind(item.material_type, preview_btn))
		info_vbox.add_child(preview_btn)

	return card


func _rebuild_sets_list() -> void:
	for child: Node in _sets_vbox.get_children():
		child.queue_free()

	for set_data: SetData in SaveManager.get_all_sets():
		_sets_vbox.add_child(_create_set_card(set_data))


func _create_set_card(set_data: SetData) -> PanelContainer:
	var unlocked: bool = SaveManager.is_set_unlocked(set_data.id)
	var have_count: int = 0
	var item_parts: PackedStringArray = PackedStringArray()
	for req_id: String in set_data.required_item_ids:
		var item: ItemData = SaveManager.get_item(req_id)
		var item_name: String = item.display_name if item != null else req_id
		if SaveManager.is_item_collected(req_id):
			have_count += 1
			item_parts.append("✓ %s" % item_name)
		else:
			item_parts.append("○ %s" % item_name)

	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.26, 0.22, 0.17, 0.96) if unlocked else Color(0.19, 0.17, 0.16, 0.92)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.95, 0.80, 0.42, 0.95) if unlocked else Color(0.45, 0.40, 0.36, 0.8)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_right = 10
	style.corner_radius_bottom_left = 10
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	card.add_theme_stylebox_override("panel", style)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	vbox.add_child(top_row)

	var title_lbl: Label = Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.text = "%s  (%d / %d)" % [set_data.display_name, have_count, set_data.required_item_ids.size()]
	top_row.add_child(title_lbl)

	var badge_lbl: Label = Label.new()
	badge_lbl.text = "★ 已喚醒解鎖" if unlocked else "收集中"
	badge_lbl.modulate = Color(1.0, 0.87, 0.45) if unlocked else Color(0.75, 0.72, 0.68)
	top_row.add_child(badge_lbl)

	var desc_lbl: Label = Label.new()
	desc_lbl.text = set_data.description
	desc_lbl.modulate = Color(0.92, 0.88, 0.82, 0.9)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(desc_lbl)

	var req_lbl: Label = Label.new()
	req_lbl.text = "所需物品：%s" % "  |  ".join(item_parts)
	req_lbl.modulate = Color(0.84, 0.92, 0.88, 0.95)
	vbox.add_child(req_lbl)

	var reward_parts: PackedStringArray = PackedStringArray()
	for decor_id: String in set_data.unlock_decor_ids:
		var decor: DecorData = SaveManager.get_decor_data(decor_id)
		reward_parts.append("自宅軟裝「%s」" % (decor.display_name if decor != null else decor_id))
	for track_id: String in set_data.unlock_ambient_ids:
		reward_parts.append("環境音軌「%s」" % AudioManager.get_ambient_display_name(track_id))

	var reward_row: HBoxContainer = HBoxContainer.new()
	reward_row.add_theme_constant_override("separation", 10)
	vbox.add_child(reward_row)

	var reward_lbl: Label = Label.new()
	reward_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reward_lbl.text = "解鎖獎勵：%s" % " ＋ ".join(reward_parts)
	reward_lbl.modulate = Color(0.98, 0.88, 0.65) if unlocked else Color(0.72, 0.68, 0.62)
	reward_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward_row.add_child(reward_lbl)

	if unlocked and not set_data.unlock_decor_ids.is_empty():
		var first_decor_id: String = set_data.unlock_decor_ids[0]
		var decor: DecorData = SaveManager.get_decor_data(first_decor_id)
		if decor != null:
			var equipped: DecorData = SaveManager.get_equipped_decor(decor.anchor_id)
			var is_equipped: bool = equipped != null and equipped.id == decor.id
			var equip_btn: Button = Button.new()
			equip_btn.text = "已擺放於自宅" if is_equipped else "立刻擺放軟裝"
			equip_btn.disabled = is_equipped
			equip_btn.pressed.connect(func() -> void:
				SaveManager.equip_decor(decor.anchor_id, decor.id)
				AudioManager.play_sfx_by_material(decor.material_type)
			)
			reward_row.add_child(equip_btn)

	return card


func _on_preview_sfx_pressed(material_type: String, btn: Button) -> void:
	AudioManager.play_sfx_by_material(material_type)
	if btn == null:
		return
	btn.pivot_offset = btn.size * 0.5
	var tween: Tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(btn, "scale", Vector2(0.92, 0.92), 0.06)
	tween.tween_property(btn, "scale", Vector2.ONE, 0.12)


func _on_reset_button_pressed() -> void:
	if not _confirm_reset_pending:
		_confirm_reset_pending = true
		_reset_btn.text = "再點一次確認清除 save.json！"
		_status_label.text = "注意：此操作會清除圖鑑、套組與軟裝進度。"
		get_tree().create_timer(3.5).timeout.connect(func() -> void:
			if _confirm_reset_pending:
				_confirm_reset_pending = false
				_reset_btn.text = "重置存檔 (測試用)"
				_status_label.text = "存檔位置：user://save.json（整理進箱自動儲存）"
		)
		return

	_confirm_reset_pending = false
	_reset_btn.text = "重置存檔 (測試用)"
	SaveManager.reset_save()
	_status_label.text = "已清除 user://save.json 並重置為初始進度！"


func _on_progress_updated(_id: String) -> void:
	if visible:
		refresh()


func _on_decor_equipped(_anchor_id: String, _decor_id: String) -> void:
	if visible:
		refresh()


func _on_save_reset() -> void:
	refresh()
