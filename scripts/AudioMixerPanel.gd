class_name AudioMixerPanel
extends PanelContainer

## 音樂混音面板 UI (AudioMixerPanel)
## 提供：
## - 主 Lo-Fi BGM 開關與音量控制
## - 至少 3 條環境白噪音軌道（雨聲、懷錶滴答、黑膠底噪）獨立開關與音量控制
## - 材質 ASMR 音效測試按鈕（驗證 0.92 ~ 1.08 隨機 pitch 與靜音防護）

var _root_vbox: VBoxContainer = null
var _ambient_list_vbox: VBoxContainer = null
var _bgm_toggle: CheckButton = null
var _bgm_slider: HSlider = null
var _bgm_value_label: Label = null


func _ready() -> void:
	_build_panel_ui()
	EventBus.audio_track_unlocked.connect(_on_tracks_changed)
	EventBus.save_reset.connect(_on_save_reset)


func _build_panel_ui() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	_root_vbox = VBoxContainer.new()
	_root_vbox.add_theme_constant_override("separation", 10)
	margin.add_child(_root_vbox)

	var header: Label = Label.new()
	header.text = "Lo-Fi 音樂混音面板"
	header.add_theme_font_size_override("font_size", 16)
	_root_vbox.add_child(header)

	_add_bgm_controls()
	_root_vbox.add_child(HSeparator.new())
	_add_ambient_controls()
	_root_vbox.add_child(HSeparator.new())
	_add_sfx_test_controls()


func _add_bgm_controls() -> void:
	var section_label: Label = Label.new()
	section_label.text = "主背景音樂 (BGM)"
	section_label.modulate = Color(0.95, 0.88, 0.76)
	_root_vbox.add_child(section_label)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_root_vbox.add_child(row)

	_bgm_toggle = CheckButton.new()
	_bgm_toggle.text = "Lo-Fi 主曲"
	_bgm_toggle.button_pressed = AudioManager.is_bgm_enabled()
	_bgm_toggle.toggled.connect(_on_bgm_toggled)
	row.add_child(_bgm_toggle)

	_bgm_value_label = Label.new()
	_bgm_value_label.custom_minimum_size = Vector2(42, 0)
	_bgm_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bgm_value_label.text = "%d%%" % int(round(AudioManager.get_bgm_volume() * 100.0))
	row.add_child(_bgm_value_label)

	_bgm_slider = HSlider.new()
	_bgm_slider.min_value = 0.0
	_bgm_slider.max_value = 1.0
	_bgm_slider.step = 0.05
	_bgm_slider.value = AudioManager.get_bgm_volume()
	_bgm_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bgm_slider.value_changed.connect(_on_bgm_volume_changed)
	_root_vbox.add_child(_bgm_slider)


func _add_ambient_controls() -> void:
	var section_label: Label = Label.new()
	section_label.text = "環境白噪音軌道"
	section_label.modulate = Color(0.82, 0.92, 0.95)
	_root_vbox.add_child(section_label)

	_ambient_list_vbox = VBoxContainer.new()
	_ambient_list_vbox.add_theme_constant_override("separation", 6)
	_root_vbox.add_child(_ambient_list_vbox)
	_rebuild_ambient_list()


func _rebuild_ambient_list() -> void:
	if _ambient_list_vbox == null:
		return
	for child: Node in _ambient_list_vbox.get_children():
		child.queue_free()

	var tracks: Array[Dictionary] = AudioManager.get_ambient_tracks_info()
	for info: Dictionary in tracks:
		var track_id: String = String(info["track_id"])
		var display_name: String = String(info["display_name"])
		var enabled: bool = bool(info["enabled"])
		var volume: float = float(info["volume"])

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_ambient_list_vbox.add_child(row)

		var toggle: CheckButton = CheckButton.new()
		toggle.text = display_name
		toggle.button_pressed = enabled
		toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		toggle.toggled.connect(_on_ambient_toggled.bind(track_id))
		row.add_child(toggle)

		var pct_label: Label = Label.new()
		pct_label.custom_minimum_size = Vector2(42, 0)
		pct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pct_label.text = "%d%%" % int(round(volume * 100.0))
		row.add_child(pct_label)

		var slider: HSlider = HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = volume
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(_on_ambient_volume_changed.bind(track_id, pct_label))
		_ambient_list_vbox.add_child(slider)

	if tracks.size() < 4:
		var hint: Label = Label.new()
		hint.text = "※ 集齊圖鑑套組可解鎖更多專屬環境音軌！"
		hint.add_theme_font_size_override("font_size", 11)
		hint.modulate = Color(0.85, 0.80, 0.68, 0.8)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_ambient_list_vbox.add_child(hint)


func _on_tracks_changed(_track_id: String) -> void:
	_rebuild_ambient_list()


func _on_save_reset() -> void:
	if _bgm_toggle != null:
		_bgm_toggle.set_pressed_no_signal(AudioManager.is_bgm_enabled())
	if _bgm_slider != null:
		_bgm_slider.set_value_no_signal(AudioManager.get_bgm_volume())
	if _bgm_value_label != null:
		_bgm_value_label.text = "%d%%" % int(round(AudioManager.get_bgm_volume() * 100.0))
	_rebuild_ambient_list()


func _add_sfx_test_controls() -> void:
	var section_label: Label = Label.new()
	section_label.text = "材質音效測試 (Pitch 0.92~1.08)"
	section_label.modulate = Color(0.88, 0.85, 0.96)
	_root_vbox.add_child(section_label)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_root_vbox.add_child(grid)

	var materials: Array[Dictionary] = [
		{"id": "paper", "label": "紙張"},
		{"id": "plastic", "label": "塑膠"},
		{"id": "metal", "label": "金屬"},
		{"id": "glass", "label": "玻璃"},
		{"id": "fabric", "label": "布料"},
		{"id": "wood_ceramic", "label": "木/陶"},
	]

	for mat: Dictionary in materials:
		var btn: Button = Button.new()
		btn.text = String(mat["label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_test_material_pressed.bind(String(mat["id"]), btn))
		grid.add_child(btn)


func _on_bgm_toggled(toggled_on: bool) -> void:
	AudioManager.set_bgm_enabled(toggled_on)


func _on_bgm_volume_changed(new_value: float) -> void:
	if _bgm_value_label != null:
		_bgm_value_label.text = "%d%%" % int(round(new_value * 100.0))
	AudioManager.set_bgm_volume(new_value)


func _on_ambient_toggled(toggled_on: bool, track_id: String) -> void:
	AudioManager.set_ambient_enabled(track_id, toggled_on)


func _on_ambient_volume_changed(new_value: float, track_id: String, pct_label: Label) -> void:
	if pct_label != null:
		pct_label.text = "%d%%" % int(round(new_value * 100.0))
	AudioManager.set_ambient_volume(track_id, new_value)


func _on_test_material_pressed(material_id: String, btn: Button) -> void:
	AudioManager.play_sfx_by_material(material_id)
	if btn == null:
		return
	btn.pivot_offset = btn.size * 0.5
	var tween: Tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(btn, "scale", Vector2(0.92, 0.92), 0.06)
	tween.tween_property(btn, "scale", Vector2.ONE, 0.12)
