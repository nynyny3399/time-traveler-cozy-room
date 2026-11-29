# 美術通則 ＆ 草圖參考 Prompt（ART_GUIDELINES）

> ⚠️ **AI 使用界線（GDD §2、AGENTS.md）**：生圖 prompt **只用於構圖／配色／氛圍的草圖參考**，不得把生成圖直接當遊戲最終美術。最終資產一律由開發者手繪。生成圖請存在專案之外（或 `assets/placeholders/` 以外不要提交）。

---

## 一、美術通則（8 條）

1. **風格**：極簡可愛手繪插畫風 — 簡潔線條 ＋ 舒適平塗／輕質感上色。不寫實、不 3D、不像素。
2. **線條**：粗細一致的圓角外輪廓，**2x 作畫座標下線寬 ≥ 8px**（Mini 縮到約 0.16 倍仍可辨識）。
3. **色彩**：每張圖主色 ≤ 5 色 ＋ 1 個點綴色；暖色為主，Lo-Fi 低飽和；三時代以色溫區分（ancient 暖木與朱紅、retro 琥珀與墨綠、future 青紫霓虹但低飽和）。
4. **光影烘焙**：陰影、暗角、高光畫進圖；**不用即時光影／發光／全螢幕混合**（掛機省 GPU）。
5. **質感**：以輕微紙紋／顆粒畫進圖內，不靠 shader。
6. **剪影優先**：軟裝與物品在縮小後仍可從剪影辨識，細節放大才看得到。
7. **視角**：房間為固定單點透視；軟裝**正面略俯視**，與房間透視一致，且畫好透視不需程式扭曲。
8. **尺寸與命名**：2x 作畫（2560x1440 房間層）、1x 出貨；檔名與資料夾見 `ROOM_ASSET_SPEC.md`；**透明背景 PNG-32**。

### 掛機效能對美術的限制
- 單層不超過 1x 1280x720；一套皮 ≤ 16 層。
- 不做全房間粒子／全螢幕發光層；窗景動畫僅限窗洞範圍的少量影格。
- 細節預算：寧可畫面乾淨留白，也不要密集小物件。

---

## 二、已預設計的素材與文案總覽

| 類別 | 內容 | 位置 |
|---|---|---|
| 物品 | 75 件草稿（30 現代＋3×15 戰利品），含材質與 ≤20 字藉口；其中 12 件已有 `.tres` 與佔位圖 | `docs/ITEM_CATALOG.md`、`resources/items/` |
| 房間 | 16 張必做層（3 時代 ×5 ＋ 1 殼層）＋現代雨夜窗景 | `docs/ROOM_ASSET_SPEC.md` |
| 軟裝 | 6 錨點；MVP 已有 6 預設＋3 解鎖款 `.tres` 與佔位圖 | `resources/decor/`、`assets/placeholders/decor/` |
| 套組 | 3 組 MVP（懷舊時光／深夜加班／時空旅人）＋V1.0 預告 | `docs/SET_UNLOCKS.md`、`resources/sets/` |
| 環境音軌 | `amb_vinyl_tick`、`amb_night_hum`、`amb_rift_drone`（音檔尚未製作；候補：蒸汽懷錶滴答、江戶竹林雨聲） | `docs/SET_UNLOCKS.md` |
| 6 大材質音效 | paper / plastic / metal / glass / fabric / wood_ceramic，各 3～4 變體 | GDD §5 |

---

## 三、6 個素材的生圖 Prompt（草圖參考用）

### 共用風格區塊（貼在每個 prompt 前面）

```
Minimalist cute hand-drawn illustration, cozy lo-fi mood, flat colors with a subtle paper-grain texture,
clean rounded outlines of consistent thick width, low-saturation warm palette (max 5 colors + 1 accent),
soft baked shadows painted into the image, NO glow effects, NO gradients-heavy lighting, NO 3D render,
NO photorealism, NO pixel art, NO text or letters, simple readable silhouette that still reads when shrunk to 420px wide.
```

### 共用負面提示（若工具支援）

```
photorealistic, 3D, pixel art, text, watermark, signature, lens flare, bloom, neon glow, particles, clutter, busy details, characters, people
```

> 透明背景：多數生圖工具無法輸出真透明。**物件類**請加 `isolated on a plain flat #FF00FF magenta background`（之後你手繪時當參考即可，不必去背）。

---

### ① 復古歐洲房間整體構圖（`retro` 皮參考）— 16:9

```
[共用風格區塊]
A cozy empty room interior seen from a fixed one-point perspective, centered vanishing point, 16:9.
Left wall, back wall with one window, right wall, and a wooden floor are all visible.
Retro European (Victorian-meets-Showa) mood: amber and deep moss-green wallpaper with a subtle damask pattern,
dark herringbone wood floor, white baseboards, a small arched window in the middle of the back wall showing
a twilight old-European street, warm interior colors. Empty room, no furniture, no characters.
Leave the back-wall lower-right area and both side walls plain so decor can be placed later.
All important content within the central 90% of the frame.
```

### ② 現代雨夜窗景（`window_view_modern_rain`）— 窗洞比例約 4:3

```
[共用風格區塊]
A view through a window at night: a quiet modern city street in the rain, a few softly lit apartment windows,
a distant street lamp, wet reflections painted as flat shapes, deep blue and teal palette with one warm yellow accent.
Straight-on view, no window frame, no glass reflections, simple layered flat shapes (sky, far buildings, near buildings, street).
Rain suggested by a few thin diagonal lines only. Calm, low contrast, designed to sit behind a window cut-out.
```

### ③ 復古留聲機（`decor_back_cabinet_top_gramophone`）— 約 5:4

```
[共用風格區塊]
A single vintage gramophone with a flared brass horn, a small wooden base and a record on the turntable,
placed on a tabletop, front view with slight top-down angle, bounded within a 5:4 frame,
isolated on a plain flat #FF00FF magenta background. Warm brass and walnut brown palette, one teal accent.
Bold readable silhouette, minimal detail, baked soft contact shadow directly beneath.
```

### ④ 雨夜小檯燈（`decor_back_cabinet_top_lamp`）— 約 5:4

```
[共用風格區塊]
A small cozy desk lamp with a rounded fabric shade and slim metal stem, switched on but the warm light is shown
only as a flat pale-yellow shade color (no glow, no light rays), standing on a tabletop,
front view with slight top-down angle, 5:4 frame, isolated on a plain flat #FF00FF magenta background.
Navy, muted blue and warm cream palette to match a rainy night. Minimal detail, baked soft contact shadow.
```

### ⑤ 時空展示架（`decor_wall_right_shelf_showcase`）— 約 4:5，預先套右牆透視

```
[共用風格區塊]
A small wall-mounted wooden display shelf with three levels, holding a few simple collectible silhouettes
(a vase, a tiny clock, a small hologram-like crystal) in muted purple, wood and cream colors.
Seen as mounted on the right-hand wall of a one-point-perspective room: the shelf is gently skewed
so its left edge is nearer the viewer than its right edge, 4:5 frame, isolated on a plain flat #FF00FF magenta background.
No glow, minimal detail, baked soft shadow under each shelf.
```

### ⑥ 預設地毯（`decor_floor_center_rug_default`）— 約 3.4:1

```
[共用風格區塊]
A simple oval floor rug seen in one-point perspective from a slightly elevated front view (flattened ellipse),
soft rose and cream colors with a thick plain border and a single simple geometric pattern in the center,
fabric texture suggested by faint paper-grain only, fills a wide 3.4:1 frame,
isolated on a plain flat #FF00FF magenta background. Baked subtle soft shadow at its edge. No tassel details.
```

---

## 四、使用建議
- 先生 ① 定下 `retro` 皮的色調與構圖，再從中抽色票（5 色）當整套皮的調色盤。
- ③④⑤⑥ 只拿來參考造型與配色，**你手繪時請依 `ROOM_ASSET_SPEC.md §5` 的尺寸與基準點重畫**。
- 每次生圖前確認有貼共用風格區塊，避免風格漂移。
