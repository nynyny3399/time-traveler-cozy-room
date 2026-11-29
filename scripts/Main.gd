class_name Main
extends Control

## 主場景控制器 (Main.tscn)
## 協調雙模式桌面視窗切換、頂部拖曳列、自宅房間、整理模式、圖鑑面板與解鎖通知橫幅。

@onready var _window_controller: WindowController = %WindowController
@onready var _loop_manager: LoopManager = %LoopManager
@onready var _top_bar: PanelContainer = %TopBar
@onready var _title_label: Label = %TitleLabel
@onready var _sort_button: Button = %SortButton
@onready var _compendium_button: Button = %CompendiumButton
@onready var _always_on_top_button: Button = %AlwaysOnTopButton
@onready var _mixer_toggle_button: Button = %MixerToggleButton
@onready var _mode_toggle_button: Button = %ModeToggleButton
@onready var _close_button: Button = %CloseButton
@onready var _content_area: Control = $MainLayout/ContentArea
@onready var _home_room_view: HomeRoomView = %HomeRoomView
@onready var _sorting_scene: SortingScene = %SortingScene
@onready var _mixer_overlay: ScrollContainer = %MixerOverlay

var _compendium_panel: CompendiumPanel = null
var _travel_panel: PanelContainer = null
var _travel_status_label: Label = null
var _travel_recall_button: Button = null
var _travel_dest_buttons: Dictionary = {} # dest_id -> Button
var _unlock_toast: PanelContainer = null
var _unlock_toast_label: Label = null
var _toast_tween: Tween = null
var _is_in_sorting_mode: bool = false


func _ready() -> void:
	_build_m4_overlays()
	_build_travel_panel()

	_top_bar.gui_input.connect(_window_controller.handle_drag_gui_input)
	_home_room_view.background_drag_input.connect(_on_room_background_drag)
	_home_room_view.sorting_zone_clicked.connect(_open_sorting_zone)
	_home_room_view.travel_dispatch_requested.connect(_open_travel_panel)
	_home_room_view.travel_recall_requested.connect(_on_travel_recall_requested)
	_sorting_scene.return_home_requested.connect(_close_sorting_mode)

	_sort_button.pressed.connect(_on_sort_button_pressed)
	_compendium_button.pressed.connect(_on_compendium_button_pressed)
	_always_on_top_button.toggled.connect(_on_always_on_top_toggled)
	_mixer_toggle_button.toggled.connect(_on_mixer_toggled)
	_mode_toggle_button.pressed.connect(_on_mode_toggle_pressed)
	_close_button.pressed.connect(_on_close_pressed)

	EventBus.window_mode_changed.connect(_on_window_mode_changed)
	EventBus.always_on_top_changed.connect(_on_always_on_top_changed)
	EventBus.compendium_unlocked.connect(_on_compendium_unlocked)
	EventBus.set_unlocked.connect(_on_set_unlocked)
	EventBus.save_reset.connect(_refresh_compendium_button)
	EventBus.travel_state_changed.connect(_on_travel_state_changed)
	EventBus.travel_ticket_changed.connect(_on_travel_ticket_changed)
	EventBus.travel_postcard_received.connect(_on_travel_postcard_received)

	# 依初始狀態同步 UI
	_refresh_compendium_button()
	_refresh_travel_panel()
	_on_window_mode_changed(_window_controller.is_mini_mode())
	_on_always_on_top_changed(_window_controller.is_always_on_top())


func _build_m4_overlays() -> void:
	_compendium_panel = CompendiumPanel.new()
	_compendium_panel.name = "CompendiumPanel"
	_compendium_panel.visible = false
	_compendium_panel.close_requested.connect(_close_compendium)
	_content_area.add_child(_compendium_panel)

	_unlock_toast = PanelContainer.new()
	_unlock_toast.name = "UnlockToast"
	_unlock_toast.visible = false
	_unlock_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unlock_toast.anchor_left = 0.5
	_unlock_toast.anchor_right = 0.5
	_unlock_toast.anchor_top = 0.0
	_unlock_toast.anchor_bottom = 0.0
	_unlock_toast.offset_left = -260.0
	_unlock_toast.offset_right = 260.0
	_unlock_toast.offset_top = 14.0
	_unlock_toast.offset_bottom = 60.0

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.22, 0.17, 0.12, 0.96)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.98, 0.84, 0.44, 0.96)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_right = 12
	style.corner_radius_bottom_left = 12
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	_unlock_toast.add_theme_stylebox_override("panel", style)
	_content_area.add_child(_unlock_toast)

	_unlock_toast_label = Label.new()
	_unlock_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_unlock_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_unlock_toast_label.modulate = Color(1.0, 0.95, 0.80, 1.0)
	_unlock_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unlock_toast.add_child(_unlock_toast_label)


func _build_travel_panel() -> void:
	_travel_panel = PanelContainer.new()
	_travel_panel.name = "TravelWishlistPanel"
	_travel_panel.visible = false
	_travel_panel.anchor_left = 0.5
	_travel_panel.anchor_right = 0.5
	_travel_panel.anchor_top = 0.5
	_travel_panel.anchor_bottom = 0.5
	_travel_panel.offset_left = -290.0
	_travel_panel.offset_right = 290.0
	_travel_panel.offset_top = -185.0
	_travel_panel.offset_bottom = 185.0

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.14, 0.14, 0.96)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.95, 0.83, 0.52, 0.95)
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_right = 14
	style.corner_radius_bottom_left = 14
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	_travel_panel.add_theme_stylebox_override("panel", style)
	_content_area.add_child(_travel_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_travel_panel.add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	vbox.add_child(header)

	var title: Label = Label.new()
	title.text = "✈️ 飛出國・指定願望景點住所"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)

	var close_btn: Button = Button.new()
	close_btn.text = "關閉"
	close_btn.pressed.connect(_close_travel_panel)
	header.add_child(close_btn)

	_travel_status_label = Label.new()
	_travel_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_travel_status_label.modulate = Color(0.98, 0.90, 0.68, 1.0)
	vbox.add_child(_travel_status_label)

	for dest: Dictionary in _loop_manager.get_all_destinations():
		var dest_id: String = String(dest["id"])
		var btn: Button = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0.0, 56.0)
		btn.text = "%s\n%s" % [String(dest["name"]), String(dest["subtitle"])]
		btn.pressed.connect(_on_travel_destination_selected.bind(dest_id))
		vbox.add_child(btn)
		_travel_dest_buttons[dest_id] = btn

	_travel_recall_button = Button.new()
	_travel_recall_button.text = "⚡ 立刻呼喚旅人回國開箱（零等待）"
	_travel_recall_button.visible = false
	_travel_recall_button.pressed.connect(_on_travel_recall_requested)
	vbox.add_child(_travel_recall_button)


func _open_travel_panel() -> void:
	if _window_controller.is_mini_mode():
		_window_controller.set_mini_mode(false)
	_close_compendium()
	_refresh_travel_panel()
	if _travel_panel != null:
		_travel_panel.visible = true


func _close_travel_panel() -> void:
	if _travel_panel != null:
		_travel_panel.visible = false


func _refresh_travel_panel() -> void:
	if _travel_panel == null or _loop_manager == null:
		return
	var state: String = _loop_manager.get_travel_state()
	var can_go: bool = _loop_manager.can_dispatch_travel()
	var cur_t: int = _loop_manager.get_ticket_progress()
	var req_t: int = _loop_manager.get_tickets_required()

	if state == "traveling":
		var dest: Dictionary = _loop_manager.get_current_destination()
		var rem: int = _loop_manager.get_travel_remaining_sec()
		_travel_status_label.text = "旅人正在「%s」掃貨中（剩餘 %02d:%02d），掛機等他回來或按下方立刻返航！" % [
			String(dest.get("name", "")),
			int(rem / 60.0),
			rem % 60,
		]
	elif state == "suitcase_ready":
		var dest: Dictionary = _loop_manager.get_current_destination()
		_travel_status_label.text = "🎁 旅人已從「%s」滿載而歸！回自宅點行李箱開箱吧。" % String(dest.get("name", ""))
	elif can_go:
		_travel_status_label.text = "✈️ 時光機票已集滿 (%d/%d)！挑一個願望景點住所出發吧：" % [cur_t, req_t]
	else:
		_travel_status_label.text = "時光機票進度：%d / %d（先整理自宅「書桌一區」或「床邊一區」即可集滿出發！）" % [cur_t, req_t]

	for dest_id: String in _travel_dest_buttons.keys():
		var btn: Button = _travel_dest_buttons[dest_id] as Button
		btn.disabled = not can_go

	if _travel_recall_button != null:
		_travel_recall_button.visible = (state == "traveling")


func _on_travel_destination_selected(destination_id: String) -> void:
	if _loop_manager.dispatch_travel(destination_id):
		var dest: Dictionary = _loop_manager.get_destination(destination_id)
		_close_travel_panel()
		_show_unlock_toast("✈️ 旅人已飛往「%s」掃貨！掛機等他回來，或點旅人立刻返航" % String(dest.get("name", "")))


func _on_travel_recall_requested() -> void:
	_loop_manager.recall_traveler_now()
	_close_travel_panel()
	var dest: Dictionary = _loop_manager.get_current_destination()
	_show_unlock_toast("🎁 旅人已從「%s」帶著爆滿行李箱回來了！快點開箱吧" % String(dest.get("name", "")))


func _on_travel_state_changed(_state: String, _destination_id: String, _target_era: String, _remaining_sec: int) -> void:
	_refresh_travel_panel()


func _on_travel_ticket_changed(_current: int, _required: int) -> void:
	_refresh_travel_panel()


func _on_travel_postcard_received(message: String) -> void:
	if not message.is_empty():
		_show_unlock_toast(message)


func _on_room_background_drag(event: InputEvent) -> void:
	if _window_controller.is_mini_mode():
		_window_controller.handle_drag_gui_input(event)


func _on_sort_button_pressed() -> void:
	_close_compendium()
	if _is_in_sorting_mode:
		_close_sorting_mode()
	else:
		_open_sorting_mode()


func _open_sorting_mode() -> void:
	if _loop_manager != null and _loop_manager.get_travel_state() == "suitcase_ready":
		_open_sorting_zone("travel_suitcase")
	else:
		_open_sorting_zone("desk")


func _open_sorting_zone(zone_id: String) -> void:
	if _window_controller.is_mini_mode():
		_window_controller.set_mini_mode(false)
	_close_compendium()
	_close_travel_panel()
	_is_in_sorting_mode = true
	_home_room_view.visible = false
	_sorting_scene.visible = true
	_sort_button.text = "回自宅"
	_mixer_toggle_button.set_pressed_no_signal(false)
	_mixer_overlay.visible = false

	var target_era: String = ""
	var custom_title: String = ""
	if zone_id == "travel_suitcase" and _loop_manager != null:
		target_era = _loop_manager.get_travel_era()
		var dest: Dictionary = _loop_manager.get_current_destination()
		custom_title = "%s 行李箱" % String(dest.get("name", "飛出國"))
	_sorting_scene.open_zone(zone_id, target_era, custom_title)


func _close_sorting_mode() -> void:
	_is_in_sorting_mode = false
	_sorting_scene.visible = false
	_home_room_view.visible = true
	_sort_button.text = "整理行李箱"


func _on_compendium_button_pressed() -> void:
	if _compendium_panel == null:
		return
	if _compendium_panel.visible:
		_close_compendium()
		return
	if _window_controller.is_mini_mode():
		_window_controller.set_mini_mode(false)
	_compendium_panel.refresh()
	_compendium_panel.visible = true


func _close_compendium() -> void:
	if _compendium_panel != null:
		_compendium_panel.visible = false


func _on_compendium_unlocked(item_id: String) -> void:
	_refresh_compendium_button()
	var item: ItemData = SaveManager.get_item(item_id)
	if item != null:
		_show_unlock_toast("圖鑑新收錄：「%s」！" % item.display_name)


func _on_set_unlocked(set_id: String) -> void:
	var set_data: SetData = SaveManager.get_set_data(set_id)
	if set_data != null:
		_show_unlock_toast("★ 套組喚醒「%s」！已解鎖自宅軟裝與環境音軌" % set_data.display_name)


func _show_unlock_toast(message: String) -> void:
	if _unlock_toast == null or _unlock_toast_label == null:
		return
	_unlock_toast_label.text = message
	_unlock_toast.visible = true
	_unlock_toast.modulate.a = 0.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_unlock_toast, "modulate:a", 1.0, 0.2)
	_toast_tween.tween_interval(2.8)
	_toast_tween.tween_property(_unlock_toast, "modulate:a", 0.0, 0.35)
	_toast_tween.tween_callback(func() -> void: _unlock_toast.visible = false)


func _refresh_compendium_button() -> void:
	if _compendium_button == null:
		return
	var collected: int = SaveManager.get_collected_count()
	var total: int = SaveManager.get_total_item_count()
	_compendium_button.text = "圖鑑 (%d/%d)" % [collected, total]


func _on_always_on_top_toggled(toggled_on: bool) -> void:
	_window_controller.set_always_on_top(toggled_on)


func _on_mixer_toggled(toggled_on: bool) -> void:
	_mixer_overlay.visible = toggled_on


func _on_mode_toggle_pressed() -> void:
	_window_controller.toggle_window_mode()


func _on_close_pressed() -> void:
	get_tree().quit()


func _on_always_on_top_changed(enabled: bool) -> void:
	_always_on_top_button.set_pressed_no_signal(enabled)
	_always_on_top_button.text = "置頂: ON" if enabled else "置頂: OFF"


func _on_window_mode_changed(is_mini_mode: bool) -> void:
	_close_button.visible = is_mini_mode
	if is_mini_mode:
		if _is_in_sorting_mode:
			_close_sorting_mode()
		_close_compendium()
		_close_travel_panel()
		_title_label.text = "時空小窩 (拖曳)"
		_sort_button.text = "整理"
		_compendium_button.visible = false
		_mode_toggle_button.text = "展開"
		_mixer_toggle_button.set_pressed_no_signal(false)
		_mixer_overlay.visible = false
		_mixer_overlay.offset_left = -280.0
	else:
		_title_label.text = "時空囤物癖的療癒小窩 — Expand Mode"
		_sort_button.text = "回自宅" if _is_in_sorting_mode else "整理行李箱"
		_compendium_button.visible = true
		_refresh_compendium_button()
		_mode_toggle_button.text = "迷你小窗"
		if not _is_in_sorting_mode:
			_mixer_toggle_button.set_pressed_no_signal(true)
			_mixer_overlay.visible = true
		_mixer_overlay.offset_left = -330.0
