class_name ItemData
extends Resource
## 物品資料：所有可整理的雜物（現代日常 / 跨時代）。

@export var id: String = ""
@export var display_name: String = ""
@export var era: String = "modern"  # modern / ancient / victorian / retro / future ...
@export var category: String = ""
@export_enum("paper", "plastic", "metal", "glass", "fabric", "wood_ceramic") var material_type: String = "paper"  # 影響音效與落地手感（對齊 6 大基礎材質）
@export_multiline var excuse_text: String = ""  # 「為什麼東西會在這裡」的藉口
@export_file("*.png") var icon_path: String = ""
@export var is_rare: bool = false


## 載入圖示；檔案缺失時回傳 null，由呼叫端產生色塊/文字佔位，不會崩潰。
func load_icon() -> Texture2D:
	if icon_path.is_empty() or not ResourceLoader.exists(icon_path):
		push_warning("ItemData '%s': icon missing at '%s'" % [id, icon_path])
		return null
	return load(icon_path) as Texture2D
