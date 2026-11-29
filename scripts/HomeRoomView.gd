class_name HomeRoomView
extends Control

## 自宅房間佔位場景 (HomeRoomView)
## 呈現：
## - 暖色系房間牆壁、木質地板與窗景佔位色塊
## - 時空旅人小人待機佔位圖（含柔和呼吸 Tween 動效）
## - 兩個固定軟裝錨點（DecorAnchorLeft / DecorAnchorRight）
## - 門口待整理行李箱佔位提示

signal background_drag_input(event: InputEvent)
signal suitcase_clicked()

@onready var _traveler_box: PanelContainer = %TravelerPlaceholder
@onready var _decor_left: PanelContainer = %DecorAnchorLeft
@onready var _decor_right: PanelContainer = %DecorAnchorRight
@onready var _suitcase_hint: PanelContainer = %SuitcasePlaceholder

var _idle_tween: Tween = null


func _ready() -> void:
	gui_input.connect(_on_background_gui_input)
	_setup_interactive_placeholder(_traveler_box, "fabric")
	_setup_interactive_placeholder(_decor_left, "wood_ceramic")
	_setup_interactive_placeholder(_decor_right, "metal")
	_setup_interactive_placeholder(_suitcase_hint, "plastic")
	if _suitcase_hint != null:
		_suitcase_hint.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _traveler_box != null:
		_traveler_box.resized.connect(_update_traveler_pivot)
	call_deferred("_start_traveler_idle_tween")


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


func _on_placeholder_clicked(event: InputEvent, node: Control, material_type: String) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			AudioManager.play_sfx_by_material(material_type)
			_play_bounce_tween(node)
			if node == _suitcase_hint:
				suitcase_clicked.emit()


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
