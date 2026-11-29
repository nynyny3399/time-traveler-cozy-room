class_name DecorData
extends Resource
## 自宅固定位軟裝款式。一個錨點可有多個款式，玩家於自宅切換。

@export var id: String = ""  # 例：decor_back_cabinet_top_gramophone
@export var display_name: String = ""
@export var anchor_id: String = ""  # 見 docs/ROOM_ASSET_SPEC.md §5
@export var era: String = "any"  # any / ancient / retro / future / modern
@export_enum("paper", "plastic", "metal", "glass", "fabric", "wood_ceramic") var material_type: String = "wood_ceramic"  # 點擊時的音效材質
@export_file("*.png") var icon_path: String = ""
@export var is_default: bool = false  # 預設款：一開始即可使用，不需解鎖


## 載入圖片；缺檔時回傳 null，由呼叫端畫色塊佔位，不會崩潰。
func load_icon() -> Texture2D:
	if icon_path.is_empty() or not ResourceLoader.exists(icon_path):
		push_warning("DecorData '%s': icon missing at '%s'" % [id, icon_path])
		return null
	return load(icon_path) as Texture2D
