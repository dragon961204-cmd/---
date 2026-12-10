# 邪祟｜V0.1 渡亡人

《邪祟》是以架空清末青溪縣為舞台的中式宇宙恐怖 RPG。這個序章原型從許硯秋的第一日早晨開始，第五日可在簿冊回顧案件，也可繼續行動。

## 啟動

以 Godot 4.5.1 標準版匯入 `project.godot`，按 F6 前請先選取主場景，或直接按 **F5** 執行專案。專案採 Compatibility 渲染器與 GDScript，無外掛依賴。建議安裝可顯示繁體中文的系統字體，如 Windows 的微軟正黑體。

```sh
godot --path .
godot --headless --path . --script res://tests/prototype.gd
```

從「縣境」移動，在「當前場景」選擇行動。時間以半小時為刻度。「存讀檔」提供三卷，可在對話、遭遇或結局期間使用。玩家可從日常著手，也可以到河運行追查票據。第三日前的調查與通報會影響周蘭的去向。

## 專案內容

- `data/prologue.tres` 保存角色、人物、地點、異術、神祇、祟異、事件與選項。內文採結構化 JSON，可用 Godot 資源檢視器或文字編輯器修改。
- `src/session.gd` 處理時段、行動、條件、關係、來源與判定。 `src/encounter.gd` 結算渡船回合， `src/saves.gd` 保存完整遊戲進度。
- [原型設計規格](docs/prototype/v0.1-design.md)
- [開發紀錄與驗證方式](docs/prototype/v0.1-development.md)
