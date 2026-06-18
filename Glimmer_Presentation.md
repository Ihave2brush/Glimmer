---
marp: true
theme: uncover
class: invert
paginate: true
backgroundColor: #0f172a
style: |
  section {
    font-family: 'PingFang TC', 'Microsoft JhengHei', sans-serif;
    text-align: left;
    display: flex;
    flex-direction: column;
    justify-content: center;
  }
  h1 { color: #38bdf8; font-size: 1.8em; margin-bottom: 0.1em; }
  h2 { color: #818cf8; border-bottom: 2px solid #312e81; padding-bottom: 5px; }
  h3 { color: #94a3b8; font-size: 0.8em; }
  code { background: #1e293b; color: #fb7185; font-size: 0.8em; }
  footer { color: #475569; font-size: 0.5em; }
  .grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 30px;
    align-items: start;
  }
  .highlight { color: #fb7185; font-weight: bold; }
  .tag { 
    display: inline-block; 
    background: #312e81; 
    padding: 2px 8px; 
    border-radius: 4px; 
    font-size: 0.6em; 
    margin-right: 5px; 
  }
---

# Glimmer
## 心靈著陸與正向記憶系統
### 2026 跨裝置情感運算期末報告

**團隊：微光守護者 (Glimmer Guardians)**
**報告人：[你的名字]**

---

## 01. 開場與願景：數位時代的隱形危機
### 為什麼我們需要 Glimmer？

- **痛點分析**：
  - 資訊過載導致的「情緒解離」與焦慮。
  - 傳統心理 App 缺乏實體感與即時干預能力。
- **研發核心**：
  - <span class="tag">跨裝置協同</span> 打造物理觸覺反饋。
  - <span class="tag">隱私保護</span> Edge AI 離線感知技術。
  - <span class="tag">溫度的 AI</span> 基於 LLM 的長程情感連續性。

---

## 02. 產品功能：日常陪伴
### Daily Companion - 建立情感錨點

<div class="grid">
<div>

- **互動核心**：
  - Lottie 寵物性格成長系統。
  - `PetState` 動態管理等級與友好度。
- **情緒座標**：
  - 每日心情打卡 (SwiftData 持久化)。
- **AI 主動介入**：
  - 偵測極端低潮時，自動啟發 Gemini 深度對話。
</div>
<div>

```swift
// PetState.swift 狀態管理
@Model final class PetState {
    var currentLevel: Int
    var friendshipPoints: Int
    // 管理寵物成長狀態
}
```
</div>
</div>

---

## 03. 產品功能：正念暫停 [重點展示]
### Mindful Pause - 蝴蝶拍拍與雙側刺激

- **EMDR 理論實作**：
  - 針對急性焦慮，透過 iPhone 與 Watch 交替震動。
- **感官解憂**：
  - **視覺**：4-7-8 節奏引導動畫。
  - **觸覺**：`CoreHaptics` 模擬氣流湧入感的漸變震動。
- **雙端聯動**：iPhone 負責左側震動，Watch 負責右側震動。

---

## 04. 產品功能：回憶博物館
### Memory Museum - 對抗生命意義感的流失

- **三層選片演算法**：
  - 歷史上的今天 ➡️ 珍藏最愛 ➡️ 時光拾遺。
- **時空感知對齊**：
  - 讀取相片 `creationDate`。
  - **自動比對**：找出當天心情紀錄，讓 AI 問出：「還記得去年這天，雖然下雨但你很開心嗎？」
- **視覺美學**：`ultraThinMaterial` 毛玻璃抽屜展示內省文字。

---

## 05. 技術架構：混合式 AI 調度機制
### Hybrid AI Orchestration

- **本地感知層 (Edge Sensing)**：
  - `NLEmbedding`：計算輸入向量，毫秒級判定自殺/危機意圖。
  - `Vision AI`：本地辨識相片物件標籤，照片不上雲端。
- **雲端推理層 (Cloud Reasoning)**：
  - **Gemini 2.5 Flash**：處理高頻日常互動。
  - **Gemini 2.5 Pro**：載入深度療癒框架處理心理危機。

---

## 06. 技術架構：跨裝置與物理同步
### WCSession & CoreHaptics

- **雙軌冗餘路徑**：
  - `sendMessage` (即時性 < 50ms)。
  - `transferUserInfo` (背景持久性保障)。
- **生物脈衝建模**：
  - 實作「雙重強效脈衝」模擬真實心跳感。
  - 解決 Watch 背景休眠問題：整合 `HKWorkoutSession` 獲取系統執行權。

---

## 07. 課堂 9 項實驗要求盤點
### Rubric Checklist ✅

| 項目 | 技術實現 |
| :--- | :--- |
| **狀態管理** | `SwiftData` (@Model) + `@Query` |
| **雙向綁定** | 心情滑竿與 TextEditor 互動 |
| **原生模型** | `NaturalLanguage` 意圖判定 + `Vision` 標籤 |
| **Alert 防禦** | `PetState` 中的 `@Transient` 全域彈窗控制 |
| **動畫效果** | `matchedGeometryEffect` + Lottie |
| **SPM 導入** | Google Generative AI / Lottie |
| **高階技術** | **WatchConnectivity** / **CoreHaptics** |

---

## 08. 代碼美學：防禦性 UI 設計

```swift
// 利用 @Transient 實作全域 Alert 防禦系統
@Transient var showNetworkErrorAlert = false
@Transient var showWatchDisconnectedAlert = false

// 優點：
// 1. UI 狀態不進入資料庫，節省效能
// 2. 統一管理所有異常分支
// 3. 確保 SwiftData 模型純粹性
```

---

## 09. 開發進度與 MVP 成果
### Git 版本演革歷程

- **Phase 1**：建立 SwiftData 神經網路與 Tab 骨架。
- **Phase 2**：完成 CoreHaptics 呼吸系統與 Lottie 整合。
- **Phase 3**：打通 Gemini 異步管線與指令注入。
- **Phase 4**：攻克 WatchOS 背景通訊與同步閃退 (SIGTRAP)。
- **目前狀態**：MVP 功能 100% 穩定，進入介面細節拋光。

---

## 10. 挑戰與遺漏：HealthKit 整合
### 下一階段的數據橋接

- **目標**：從 `HealthStore` 讀取 HRV (心率變異度) 與靜止心率。
- **挑戰**：
  - 隱私授權流程的非同步處理。
  - **閉環系統**：當 HRV 劇烈下降時，App 主動推送「正念暫停」通知。
- **現狀**：已建立服務類別，尚待細節聯調。

---

## 11. 挑戰與遺漏：動畫系統優化
### 靈動性與性能的權衡

- **問題**：Lottie 雖然精美，但缺乏對物理參數（如碰撞、速度）的即時反應。
- **方案**：
  - 考慮引入 `SpriteKit` 或 `Rive` 來實作更具物理感的寵物交互。
  - 目前透過 SwiftUI `spring()` 動畫輔助，達成基礎震盪效果。

---

# 12. 結語與 Q&A
### 讓科技成為溫暖的微光

**微光守護者：Glimmer Project**
**感謝聆聽，期待您的建議**

---
