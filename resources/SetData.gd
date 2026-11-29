class_name SetData
extends Resource
## 圖鑑成套主題：集齊 required_item_ids 後，解鎖軟裝款式與環境音軌。

@export var id: String = ""  # 例：set_nostalgia
@export var display_name: String = ""
@export var era: String = "cross"  # modern / ancient / retro / future / cross
@export_multiline var description: String = ""
@export var required_item_ids: PackedStringArray = PackedStringArray()
@export var unlock_decor_ids: PackedStringArray = PackedStringArray()
@export var unlock_ambient_ids: PackedStringArray = PackedStringArray()  # 對應 audio/ambient/{id}.ogg


## 傳入已收錄的 item id 集合（Dictionary 當 set 用），判斷是否集齊。
func is_complete(collected: Dictionary) -> bool:
	if required_item_ids.is_empty():
		return false
	for item_id: String in required_item_ids:
		if not collected.has(item_id):
			return false
	return true
