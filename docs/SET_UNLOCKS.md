# 圖鑑成套 ➔ 解鎖軟裝＆環境音軌（SET_UNLOCKS）

> 為 M4 鋪路。MVP 的 3 個套組**全部只用現有 12 個 `.tres` 物品**，因此現在就能測試解鎖閉環，不必等新物品入庫。
> 完整物品見 `ITEM_CATALOG.md`；軟裝錨點見 `ROOM_ASSET_SPEC.md §5`。

---

## 1. MVP 測試套組（3 組）

| set_id | 名稱 | 時代 | 需集齊的物品（item id） | 解鎖軟裝 | 解鎖環境音軌 |
|---|---|---|---|---|---|
| `set_nostalgia` | 懷舊時光組 | retro | `pocket_watch`, `vinyl_record`, `wind_chime` | **復古留聲機**（`decor_back_cabinet_top_gramophone` → 錨點 `back_cabinet_top`） | **黑膠底噪＋懷錶滴答**（`amb_vinyl_tick`） |
| `set_late_night` | 深夜加班組 | modern | `receipt`, `tangled_earphones`, `thermos` | **雨夜小檯燈**（`decor_back_cabinet_top_lamp` → 錨點 `back_cabinet_top`） | **深夜家電嗡嗡聲**（`amb_night_hum`） |
| `set_cross_era` | 時空旅人組 | cross | `roman_amphora`, `quill_pen`, `hologram_cat` | **時空展示架**（`decor_wall_right_shelf_showcase` → 錨點 `wall_right_shelf`） | **時空裂縫低鳴**（`amb_rift_drone`） |

設計理由：
- 三組各用不同時代（復古／現代／跨時代混搭），測得到「單時代成套」與「跨時代成套」兩種判定。
- 兩組軟裝共用同一錨點 `back_cabinet_top`，**順便驗證「同一錨點多款式切換」**（M4 的核心 UI）。
- 單隻襪子／零錢／護唇膏刻意不入套組，用來驗證「未入套物品也正常收進圖鑑」。

### 判定規則
- 套組 = 一組 `item_id` 清單；**全部在圖鑑中已收錄**即解鎖（收錄＝至少整理進箱子 1 次）。
- 解鎖是**永久且單向**的（零失敗壓力，不會因任何操作失去）。
- 已解鎖軟裝可在自宅隨時切換、可切回 `default`；已解鎖音軌加入混音面板，可獨立開關與調音量。
- 解鎖當下給輕量回饋（彈跳 Tween＋提示文字＋對應材質音），不阻斷操作。

---

## 2. 環境音軌規格（佔位階段）

路徑 `audio/ambient/`，格式 `.ogg`（可循環）。缺檔時 AudioManager 必須靜默 fallback＋`push_warning`，不得 crash。

| track_id | 檔名 | 說明（給你製作用） | 循環 | 建議長度 |
|---|---|---|---|---|
| `amb_vinyl_tick` | `amb_vinyl_tick.ogg` | 黑膠唱針底噪（細微爆音）＋遠處懷錶規律滴答，節奏約 1 秒 1 下 | 是 | 60–90 s，首尾可無縫 |
| `amb_night_hum` | `amb_night_hum.ogg` | 冰箱／變壓器低頻嗡嗡聲＋偶爾電腦風扇起伏，深夜感 | 是 | 60–90 s |
| `amb_rift_drone` | `amb_rift_drone.ogg` | 空靈低頻長音，偶有高頻微光閃爍，像時空裂縫的呼吸 | 是 | 60–90 s |

GDD 提過的後續音軌（V1.0 候補，不在 MVP）：蒸汽懷錶滴答、江戶竹林雨聲。

---

## 3. 資料結構草案（供 M4 與 Claude Code 產檔用）

兩個 `Resource` 類別已建立（`resources/DecorData.gd`、`resources/SetData.gd`），並已產出 9 個 `resources/decor/*.tres`（6 預設＋3 解鎖款）與 3 個 `resources/sets/*.tres`；以下為草案摘要，實際欄位以程式碼為準（另有 `material_type`、`SetData.era`/`description`、`is_complete()`）：

```gdscript
# resources/DecorData.gd
class_name DecorData extends Resource
@export var id: String            # 例：decor_back_cabinet_top_gramophone
@export var display_name: String  # 例：復古留聲機
@export var anchor_id: String     # 例：back_cabinet_top
@export var era: String           # ancient / retro / future / modern
@export_file("*.png") var icon_path: String
@export var is_default: bool = false

# resources/SetData.gd
class_name SetData extends Resource
@export var id: String            # 例：set_nostalgia
@export var display_name: String
@export var required_item_ids: PackedStringArray
@export var unlock_decor_ids: PackedStringArray
@export var unlock_ambient_ids: PackedStringArray
```

產檔位置：`resources/decor/*.tres`（DecorData）、`resources/sets/*.tres`（SetData）。

### 存檔欄位建議（`user://save.json`）

```json
{
  "version": 1,
  "codex": ["pocket_watch", "vinyl_record"],
  "unlocked_sets": ["set_nostalgia"],
  "unlocked_decor": ["decor_back_cabinet_top_gramophone"],
  "unlocked_ambient": ["amb_vinyl_tick"],
  "equipped_decor": { "back_cabinet_top": "decor_back_cabinet_top_gramophone" },
  "current_era_skin": "retro",
  "mixer": { "amb_vinyl_tick": { "on": true, "volume": 0.6 } }
}
```

`unlocked_*` 可由 `codex` ＋套組定義重算，存檔只作為快取；**載入時以重算為準**，避免日後調整套組內容造成存檔不一致。

---

## 4. 完整版套組方向（V1.0 預告，MVP 不做）

由 `ITEM_CATALOG.md` 的 75 件物品延伸，預計每時代 3–4 組、現代 3–4 組，共約 12–15 組。例如：
- 江戶雨聲組：`edo_folding_fan`＋`bamboo_sprinkler`＋`sake_cup` ➔ 竹林雨聲
- 蒸汽時代組：`steam_whistle`＋`brass_telescope`＋`gaslamp_shade` ➔ 蒸汽懷錶滴答
- 未來霓虹組：`neon_sign`＋`data_crystal`＋`hologram_cat` ➔ 霓虹電流嗡鳴
