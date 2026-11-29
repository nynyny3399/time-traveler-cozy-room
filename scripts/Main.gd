class_name Main
extends Control

## 主場景控制器 (Main.tscn)
## 協調雙模式桌面視窗切換、頂部拖曳列、自宅房間、整理模式與音樂混音面板顯示。

@onready var _window_controller: WindowController = %WindowController
@onready var _top_bar: PanelContainer = %TopBar
@onready var _title_label: Label = %TitleLabel
@onready var _sort_button: Button = %SortButton
@onready var _always_on_top_button: Button = %AlwaysOnTopButton
@onready var _mixer_toggle_button: Button = %MixerToggleButton
@onready var _mode_toggle_button: Button = %ModeToggleButton
@onready var _close_button: Button = %CloseButton
@onready var _home_room_view: HomeRoomView = %HomeRoomView
@onready var _sorting_scene: SortingScene = %SortingScene
@onready var _mixer_overlay: ScrollContainer = %MixerOverlay

var _is_in_sorting_mode: bool = false


func _ready() -> void:
	_top_bar.gui_input.connect(_window_controller.handle_drag_gui_input)
	_home_room_view.background_drag_input.connect(_on_room_background_drag)
	_home_room_view.suitcase_clicked.connect(_open_sorting_mode)
	_sorting_scene.return_home_requested.connect(_close_sorting_mode)

	_sort_button.pressed.connect(_on_sort_button_pressed)
	_always_on_top_button.toggled.connect(_on_always_on_top_toggled)
	_mixer_toggle_button.toggled.connect(_on_mixer_toggled)
	_mode_toggle_button.pressed.connect(_on_mode_toggle_pressed)
	_close_button.pressed.connect(_on_close_pressed)

	EventBus.window_mode_changed.connect(_on_window_mode_changed)
	EventBus.always_on_top_changed.connect(_on_always_on_top_changed)

	# 依初始狀態同步 UI
	_on_window_mode_changed(_window_controller.is_mini_mode())
	_on_always_on_top_changed(_window_controller.is_always_on_top())


func _on_room_background_drag(event: InputEvent) -> void:
	if _window_controller.is_mini_mode():
		_window_controller.handle_drag_gui_input(event)


func _on_sort_button_pressed() -> void:
	if _is_in_sorting_mode:
		_close_sorting_mode()
	else:
		_open_sorting_mode()


func _open_sorting_mode() -> void:
	if _window_controller.is_mini_mode():
		_window_controller.set_mini_mode(false)
	_is_in_sorting_mode = true
	_home_room_view.visible = false
	_sorting_scene.visible = true
	_sort_button.text = "回自宅"
	# 進入整理模式先收起右側混音面板，避免遮擋雜物區（仍可隨時手動點「混音」開啟）
	_mixer_toggle_button.set_pressed_no_signal(false)
	_mixer_overlay.visible = false
	_sorting_scene.ensure_session_started()


func _close_sorting_mode() -> void:
	_is_in_sorting_mode = false
	_sorting_scene.visible = false
	_home_room_view.visible = true
	_sort_button.text = "整理行李箱"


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
		# 切換回 Mini Mode 掛機時，自動回到乾淨的自宅畫面
		if _is_in_sorting_mode:
			_close_sorting_mode()
		_title_label.text = "時空小窩 (拖曳)"
		_sort_button.text = "整理"
		_mode_toggle_button.text = "展開"
		_mixer_toggle_button.set_pressed_no_signal(false)
		_mixer_overlay.visible = false
		_mixer_overlay.offset_left = -280.0
	else:
		_title_label.text = "時空囤物癖的療癒小窩 — Full Mode"
		_sort_button.text = "回自宅" if _is_in_sorting_mode else "整理行李箱"
		_mode_toggle_button.text = "迷你 420x260"
		if not _is_in_sorting_mode:
			_mixer_toggle_button.set_pressed_no_signal(true)
			_mixer_overlay.visible = true
		_mixer_overlay.offset_left = -330.0
