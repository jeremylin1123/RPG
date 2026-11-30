# Verification

## 2026-11-30 Hit / Death / Prone Prototype

新增玩家揮劍與雙方生命、史萊姆受擊／攤平淡出、玩家八方向趴倒／武器脫手，以及僵直滑桿、R 重試。旅者 Blender 原檔只讀，獨立模型保存於 `C:/Users/User/rpg-stage/traveler-combat-v1/traveler-death.blend`。

- `tools/verify.ps1` exit 0：匯入、啟動、基礎地圖測試（開／關編輯器）與原有八方向史萊姆攻擊測試均通過。
- `verify_combat.gd` 回報 `failures=0`：八方向揮劍、每劍一次傷害、受擊恢復／中止蓄力、牆壁／背後／射程外不命中、致命傷直接進死亡、屍體移除碰撞、攤平後淡出並釋放；另驗證零僵直仍可操作且保留無敵、0.45 秒僵直確實阻止控制、八方向人物死亡停最後一格、編輯器暫停人物死亡、恢復存活狀態。最後在 World 實際注入 R，確認血量和三隻怪物恢復、試調 0.35 秒僵直值保留。新增 R 流程後已另跑此測試，exit 0。
- Blender MCP safe mode 內完成 64 張旅者死亡透明原圖。放大看圖後修正腿骨轉向，將原本交叉的腳改為分開；最終兩腳骨位置 x 為 -0.298 與 +0.318。手臂用兩節骨求解並調整手部朝向，保持手與地面分離。八個離散姿勢的可見網格最低點均為 Z=0.001；第 4～8 格脫手劍對 Head／Top／Shorts／Arms／Legs／Boots 的 BVH overlap 全部為零。這是離散輸出影格的檢查，未宣稱任意連續時間都經過穿模求解。手指仍沿用握拳造型。
- 第一輪遊戲看圖發現原站立裁切會切掉攤平水灘：死亡來源有效邊界達 x=37..475、y=222..499。改用 `(16,80,496,512)` → 240×216，維持來源中心 (256,296) 與 0.5 像素比例；八色全部重建。最終八色八方向共 704 張受擊／死亡圖集畫格均非空、有效 alpha 不接觸畫格邊；旅者 64 張死亡原圖皆完整落在 `(16,16,496,496)` 裁切內。
- 第二輪正常 OpenGL 實錄 `capture_combat.gd` exit 0：實際輸入三劍擊倒靶怪，確認怪物消失、玩家仍五點生命；另由史萊姆真正撲撞扣掉最後一點生命，確認趴倒結束。分別 80 與 60 格、20 fps、600×360。重新檢查 contact.png，水灘完整、核心熄滅後連影子淡出，趴姿及旁邊武器清楚可辨。HTML 使用無損動畫 WebP，另留 PNG、GIF；HUD 實機截圖確認生命、僵直滑桿及重試按鈕位置。
- 最終 Windows Release 匯出 exit 0。`RPG.exe` 在獨立目錄執行 120 格後 exit 0，log 無錯誤；正式 PCK 隔離測試回報 `editor_absent=true editing=false failures=0`。

交付位於 `C:/Users/User/rpg-stage/slime-combat-v2/`。`RPG.exe` 與 `RPG.pck` 同目錄使用。尚未新增音效、掉寶、可拾取的劍或存檔；生命與僵直數值仍是試玩用設定。

## 2026-11-30 Slime Attack Prototype

沿用既有六格 Blender 攻擊姿勢，接入八色、八方向單次攻擊、蓄力鎖定方向、碰撞撲撞、收勢冷卻與玩家閃光／擊退。未新增血量、玩家反擊、死亡流程或音效。

- `tools/verify.ps1`：exit 0。匯入及啟動成功，`verify.gd` 在開啟／關閉開發編輯器兩種設定均 `failures=0`。
- `verify_slime_attack.gd`：`colors=8 facings=8 hit/miss/wall/cooldown/editor/bounds failures=0`。八色每一方向都有六格、總長 0.8 秒且不循環；另以實際物理步進驗證八方向命中及擊退、無敵時間、側移閃避、牆壁阻擋、收勢冷卻、編輯器中止與巡邏範圍。
- 正常 OpenGL 執行 `capture_slime_attack.gd`：命中錄製 `hits=1`，閃避錄製 `hits=0`。各 40 格、20 fps、480×300，腳本擷取實際 viewport。已檢查蓄力、接觸、閃光與收勢畫面；未以概念合成圖代替實機畫面。
- moss 48 張攻擊原圖的有效 alpha 邊界皆位於遊戲裁切範圍內；八色沿用同一模型動作與裁切基準。
- Windows Release 匯出 exit 0，`RPG.exe` headless 執行 120 格後 exit 0、log 無錯誤；獨立 staging 目錄掛載正式 PCK 的 `release_probe.gd` 回報 `editor_absent=true editing=false failures=0`。
- `git diff --check` 通過。

執行版與實錄保留於 `C:/Users/User/rpg-stage/slime-attack-v1/`。`preview.html` 為原速命中／閃避對照，使用無損動畫 WebP；另提供 GIF。可執行檔須與同目錄的 `RPG.pck` 一起使用，未提交匯出品。圖集建置、實錄及預覽合成腳本已留在專案，未改動 Blender 來源檔。

## Previous Base Verification

2026-11-29，Windows，工作分支 rpg/base。Godot 標準版：

```text
C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe
4.7.2.stable.official.ed1daf0bf
```

由官方 godotengine/godot 的 GitHub latest release API 確認 4.7.2-stable，下載 Windows 標準 zip 至 C:/Users/User/rpg-stage，解壓至 C:/Tools/Godot。已存在相符的 Windows export templates，無需另安裝。

## Final Results

| 驗證 | 實際結果 |
| --- | --- |
| headless editor --import | exit 0，無 script error |
| headless --path . --quit | exit 0 |
| verify.gd，ENABLE_LEVEL_EDITOR=false | failures=0，工具未載入 |
| verify.gd，ENABLE_LEVEL_EDITOR=true | failures=0，含編輯器放置、刪除、存檔及載入 |
| JSON round trip | 全部欄位序列化一致 |
| 正常圖形執行＋F1 截圖 | error=0，editing=true，1920×1080 PNG |
| Windows Release 匯出 | exit 0，輸出於 repository 外 staging |
| 最終 RPG.pck 獨立目錄隔離測試 | editor_absent=true editing=false failures=0 |
| 最終 RPG.exe headless --quit | Start-Process -Wait，exit 0，log 無錯誤 |

兩次最終 verify.gd 輸出皆為：

```text
VERIFY props=10 spawners=1 monsters=3 collisions=3 round_trip=OK failures=0
```

測試另檢查 WASD、四方向鍵及 F1 的 Godot 常數綁定、道具／怪物分別計數、地面 135 格、腳底柵欄碰撞、移動／減速、八方向動畫切換、巡邏圓約束、defeat 移除與倒數補生、重建不累加邊界。補生測試縮短剩餘倒數，不等待完整 5 秒。

編輯器以 user://verification-map.json 測試寫檔及載入。headless 不驗證作業系統剪貼簿互通；實作成功寫檔後呼叫 DisplayServer.clipboard_set。

## Reproduce Release Isolation

先在專案執行 Windows Release 匯出，再從 staging 執行，不能留在含原始碼的專案目錄：

```powershell
$godot = 'C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe'
Copy-Item -LiteralPath tests/release_probe.gd -Destination C:/Users/User/rpg-stage/release_probe.gd
Set-Location C:/Users/User/rpg-stage
$env:ENABLE_LEVEL_EDITOR = 'true'
& $godot --headless --path C:/Users/User/rpg-stage --main-pack C:/Users/User/rpg-stage/RPG.pck --script C:/Users/User/rpg-stage/release_probe.gd
$run = Start-Process -FilePath C:/Users/User/rpg-stage/RPG.exe -ArgumentList '--headless','--quit','--log-file','C:/Users/User/rpg-stage/release-run.log' -WindowStyle Hidden -Wait -PassThru
$run.ExitCode
```

## Screenshot

`C:/Users/User/rpg-stage/meadow-editor.png`

正常 OpenGL 圖形執行，NVIDIA GeForce RTX 5070 Ti。capture.gd 以 F1 打開工具後擷取實際 viewport，已人工視覺檢查紅色碰撞區、綠色巡邏圓、角色、怪物與繁中面板；沒有錄影。

## Corrections During Verification

- 方向鍵常數檢查找到左右鍵碼錯誤，已修正並完整重跑通過。
- 初次 PCK probe 從原始碼目錄執行，Godot 補讀本機 editor_tools，造成隔離檢查失敗；改在 staging 用最終匯出 PCK 驗證成功，匯出檔本身未包含工具。
- release template 不接受 --path，且不可依賴外部 --script override；實際 exe 改用等待退出及 log 做啟動檢查，資源隔離及 F1 檢查由標準 Godot 掛載正式 PCK 執行。誤啟動的測試程序已結束。

所有匯出、下載及截圖保留於 staging，沒有提交至 Git。
