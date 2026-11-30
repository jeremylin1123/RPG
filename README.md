# Meadow RPG Base

可執行的 Godot 4.3+ GDScript 2.5D／3/4 俯視 RPG 基底。已使用 **4.7.2.stable.official.ed1daf0bf** 標準版驗證；草地場景使用 PNG 素材，旅者與八色史萊姆使用 Blender 預渲染圖集。

## Run

Godot：`C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe`，GUI 版位於同資料夾。匯入根目錄 `project.godot`，按 F5 執行。或在專案目錄執行：

```powershell
$godot = 'C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe'
& $godot --path .
# 開發編輯器：須讓 Godot 繼承此環境變數
$env:ENABLE_LEVEL_EDITOR = 'true'
& $godot --path .
```

WASD／方向鍵平滑八方向移動；F1 開關允許的編輯器。靠近中央草地的史萊姆會觸發撲撞，可在蓄力時側移閃避。基準 1920×1080、預設視窗 1280×720。`canvas_items` + `expand` 保持比例，長寬比改變時擴展可見世界。Camera2D 跟隨玩家，限制於地圖邊界。建議視窗至少 1280×720；極小視窗文字會變小。

## Slime Attack Prototype

八色共用八方向、六格單次攻擊：後縮 → 壓扁蓄力 → 撲出 → 命中姿勢 → 回彈 → 收回，全長 0.8 秒。前 0.34 秒鎖定方向並蓄力，第 2–3 格以 470 px/s 撲撞，結束後冷卻 1.3 秒。史萊姆會在 230 px 內注意到位於巡邏範圍內的玩家，靠近到 108 px 後攻擊；蓄力後不再追蹤玩家方向。

撲撞使用角色碰撞掃掠，碰到人物或牆壁就停止前進。命中時玩家短暫暖色閃光、硬直 0.18 秒並受碰撞限制擊退；0.85 秒內不重複受擊。開啟地圖編輯器會中止攻擊與受擊反應。這版沒有血量、死亡、玩家反擊或音效。

攻擊原圖沿用本機原創 Blender 輸出 `C:/Users/User/rpg-stage/monsters/slime/frames`，未另外下載或生成素材。可用 `python tools/build_slime_atlas.py <frames_dir>` 重建全部圖集。`tests/capture_slime_attack.gd` 以實際遊戲邏輯錄下命中與閃避兩種情況：

```powershell
& $godot --path . --fixed-fps 60 --script res://tests/capture_slime_attack.gd
python tools/build_slime_attack_preview.py C:/Users/User/rpg-stage/slime-attack-v1
```

預設輸出 `C:/Users/User/rpg-stage/slime-attack-v1/`，每種 40 張 480×300 PNG、20 fps；可用 `SLIME_CAPTURE_DIR` 環境變數指定位置。

## Development Editor

必須同時滿足 `(OS.has_feature("editor") OR OS.has_feature("level_editor")) AND ENABLE_LEVEL_EDITOR=true`。標準編輯器執行檔有 editor feature；自訂開發匯出需另建 preset，加 level_editor 並包含 editor_tools。正式 Windows Release 無該 tag，排除 `editor_tools/*`、測試與文件，沒有 editor autoload 或靜態相依。World 僅於 gate 後動態載入。PCK 隔離測試證實工具不存在、即使 env=true，F1 仍無作用；此設計不防止使用者替換整個遊戲程式。

「地圖工作台 / DEV」提供「放置樹木／柵欄／岩石／生怪點」、「繪製碰撞格」、「橡皮擦」、「對齊 128×128 網格」。左鍵放置、右鍵刪除，紅色為碰撞、綠色為巡邏半徑。編輯時停止玩家控制、怪物巡邏與補生倒數。

「匯出 JSON（檔案＋剪貼簿）」選定檔名並成功寫檔後才複製；取消不變更。「載入 JSON」先驗證，失敗保留場景並顯示錯誤。編輯會重建世界，重設玩家位置與怪物；目前沒有 undo/redo。新增生怪點固定 2 隻／5 秒／200 px，可在 JSON 修改。

## Structure

```text
project.godot
export_presets.cfg
scenes/          World.tscn  Player.tscn  Monster.tscn  Prop.tscn
scripts/         world.gd  player.gd  monster.gd  spawner.gd  map_data.gd
assets/          ground/player/slime/tree/fence/rock/shadow.svg
data/maps/       meadow.json
editor_tools/    level_editor.gd  overlay.gd
docs/            map-schema.md  verification.md
tests/           verify.gd  capture.gd  release_probe.gd
tools/           verify.ps1
```

scripts/world.gd 建圖與 gate；map_data.gd 驗證並序列化；spawner.gd 維護怪物數量及補生；monster.gd 巡邏並提供 defeat()。`.godot/` 與匯出成品不提交，`.uid` 及 `.import` sidecar 應提交。

## Scene Trees

```text
World (Node2D)
├─ GroundLayer (TileMapLayer; 128×128)
├─ EntitiesLayer (Node2D; y_sort_enabled=true)
│  ├─ Player (CharacterBody2D)
│  ├─ Prop* (StaticBody2D; runtime)
│  └─ Monster* (CharacterBody2D; runtime)
├─ Spawners (runtime controllers)
├─ Collisions (authored static bodies)
├─ Bounds (4 generated perimeter bodies)
├─ Camera2D
├─ HUD (CanvasLayer → Title, Hint)
├─ CanvasLayer (development editor; conditional)
└─ Node2D (development overlay; conditional)

Player (CharacterBody2D; scale never flipped)
├─ CollisionShape2D (horizontal capsule; feet)
└─ Visuals (Node2D; never flipped)
   ├─ Shadow (Sprite2D; translucent ellipse)
   └─ AnimatedSprite2D (8 facings x idle / walk / attack; foot pivot)
```

## Verification

```powershell
powershell -ExecutionPolicy Bypass -File tools/verify.ps1
$env:ENABLE_LEVEL_EDITOR = 'true'
& $godot --path . --resolution 1920x1080 --script tests/capture.gd
& $godot --headless --path . --export-release 'Windows Release' C:/Users/User/rpg-stage/RPG.exe
```

測試涵蓋實際建圖數量、JSON round trip、錯誤資料、移動與減速、八方向動畫、怪物移除及倒數補生、重建邊界、編輯器放置／刪除／檔案載入匯出。`verify_slime_attack.gd` 另驗證八色攻擊資源、八方向命中與擊退、閃避、牆壁阻擋、無敵時間、收勢冷卻及編輯器中止。失敗退出碼 1。capture.gd 正常圖形模式啟動 World，注入 F1，等待渲染後輸出 `C:/Users/User/rpg-stage/meadow-editor.png`，不錄影。詳細紀錄與正式隔離指令見 `docs/verification.md`。

## Limits and Next Steps

- 已有史萊姆撲撞與玩家受擊反應；尚無血量、玩家戰鬥輸入或遊戲進度存檔，怪物提供 defeat() 擴充點。
- 隨機巡邏＋物理滑動，尚無尋路，複雜障礙可能暫時卡住。圓邊界採簡單位置校正。
- 尚無 undo/redo、拖曳、未儲存離開提示、生怪參數表單。
- 驗證結構與數值，尚不檢查出生點是否落在阻擋區；設計者應保留走道。
- 單一地面 tile，尚無逐格材質／區塊串流；角色動作為 Blender 預渲染圖集，見 `assets/traveler/` 與 `tools/build_traveler_atlas.py`；attack 影格已備妥，尚未接戰鬥輸入。
- UI 技能搜尋結果偏行銷頁及手機回饋，不適用本工具，採一般原則：清楚標籤、對比、48 px 按鈕與狀態回饋。
