class_name Main
extends Control

## 主場景控制器 (Main.tscn)
## 協調雙模式桌面視窗切換、頂部拖曳列、自宅房間佔位場景與音樂混音面板顯示。

@onready var _window_controller: WindowController = %WindowController
@onready var _top_bar: PanelContainer = %TopBar
@onready var _title_label: Label = %TitleLabel
@onready var _always_on_top_button: Button = %AlwaysOnTopButton
@onready var _mixer_toggle_button: Button = %MixerToggleButton
@onready var _mode_toggle_button: Button = %ModeToggleButton
@onready var _close_button: Button = %CloseButton
@onready var _home_room_view: HomeRoomView = %HomeRoomView
@onready var _mixer_overlay: ScrollContainer = %MixerOverlay


func _ready() -> void:
	_top_bar.gui_input.connect(_window_controller.handle_drag_gui_input)
	_home_room_view.background_drag_input.connect(_on_room_background_drag)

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
		_title_label.text = "時空小窩 (拖曳)"
		_mode_toggle_button.text = "展開"
		_mixer_toggle_button.set_pressed_no_signal(false)
		_mixer_overlay.visible = false
		_mixer_overlay.offset_left = -280.0
	else:
		_title_label.text = "時空囤物癖的療癒小窩 — Full Mode"
		_mode_toggle_button.text = "迷你 420x260"
		_mixer_toggle_button.set_pressed_no_signal(true)
		_mixer_overlay.visible = true
		_mixer_overlay.offset_left = -330.0
