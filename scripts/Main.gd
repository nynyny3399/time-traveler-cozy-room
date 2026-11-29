class_name Main
extends Control

## 主場景控制器 (Main.tscn)
## 協調雙模式桌面視窗切換、頂部拖曳列、自宅房間、整理模式、圖鑑面板與解鎖通知橫幅。

@onready var _window_controller: WindowController = %WindowController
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
var _unlock_toast: PanelContainer = null
var _unlock_toast_label: Label = null
var _toast_tween: Tween = null
var _is_in_sorting_mode: bool = false


func _ready() -> void:
	_build_m4_overlays()

	_top_bar.gui_input.connect(_window_controller.handle_drag_gui_input)
	_home_room_view.background_drag_input.connect(_on_room_background_drag)
	_home_room_view.sorting_zone_clicked.connect(_open_sorting_zone)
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

	# 依初始狀態同步 UI
	_refresh_compendium_button()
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
	_open_sorting_zone("travel_suitcase")


func _open_sorting_zone(zone_id: String) -> void:
	if _window_controller.is_mini_mode():
		_window_controller.set_mini_mode(false)
	_close_compendium()
	_is_in_sorting_mode = true
	_home_room_view.visible = false
	_sorting_scene.visible = true
	_sort_button.text = "回自宅"
	_mixer_toggle_button.set_pressed_no_signal(false)
	_mixer_overlay.visible = false
	_sorting_scene.open_zone(zone_id)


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
