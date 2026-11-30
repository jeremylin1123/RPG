# 素材來源與授權

更新：2026-11-30。本遊戲會商業販售，加入外部素材前須確認授權並記在這裡。

## 外部素材

| 用途 | 來源 | 作者 | 授權 | 取得日期 | 改動 |
| --- | --- | --- | --- | --- | --- |
| `assets/building` 的門、窗、煙囪、老虎窗、時鐘、風向標、屋脊飾、百葉、橫木、直木；花台的木盒 | [FreeArt – Reusable art for building houses](https://opengameart.org/content/freeart-resuable-art-for-building-houses) | Cator / SpriteAttack | CC0 | 2026-11-30 | 由 SVG 裁切、加筆觸變化 |
| `assets/decor/fruit_*.png` | [2D Game Icons – Fruits & Vegetables](https://opengameart.org/content/2d-game-icons-fruits-vegetables) | Tanya Riarey | 多重授權，本專案採 CC0；作者註明可不署名 | 2026-11-30 | 縮小、加深色外緣；紅蘋果由青蘋果改色 |

原檔保存於 `art/source/`（`.gdignore`，不匯入也不進正式版）。CC0 不要求署名；上市時可在製作名單列出作者致謝。

## 專案自製

- 小石頭、礁石：由既有 `assets/meadow/rock*.png` 縮放、組合、調色。
- 貝殼、海螺、海星、珊瑚、海草、漂流木、壁燈、招牌：`tools/build_decor_assets.py` 內的原創向量圖。
- 牆面、屋頂、木框材質：同一腳本以程式繪製，淺色底可在遊戲內染色。
- 海水、沙灘、道路混合：`shaders/terrain.gdshader`；泥土質感與柵欄零件由 `tools/build_terrain_assets.py` 取自既有草原素材。
- 花台的花：既有 `assets/meadow/flower_cluster.png`。
