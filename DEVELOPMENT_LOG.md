# Glimmer 專案開發深度日誌

本文件詳盡紀錄了 Glimmer 專案從零到一的開發歷程，包含核心功能的技術實現方案、遭遇的挑戰及優化細節。

---

## 🏗️ 核心架構設計 (Foundation)
### **2026-05-24 | 專案初始化與資料工程**
- **[9916ff2] [f7568e8] 建立持久化神經網路**:
    - **技術內容**: 引入 **SwiftData** 作為本地端資料大腦。
    - **實現細節**: 定義 `MoodRecord` (紀錄情緒座標與筆記)、`MemoryAsset` (儲存相片標識符與感恩內省文字) 以及 `PetState` (管理寵物成長數值、等級與形態)。
- **[6cfccd3] 導覽系統建構**:
    - **實現內容**: 實作 `MainTabView` 全域導覽骨架。
    - **技術重點**: 確保三個主要視圖之間資料獨立且生命週期解耦。

---

## 🌸 階段一：日常陪伴 (Daily Companion)
### **2026-05-24 | 互動邏輯與輕量化儲存**
- **核心功能**: 實作寵物互動區域與心情打卡功能。
- **實現細節**: 
    - 利用 `@AppStorage` 儲存使用者名稱與寵物類型，達成零延遲的個性化加載。
    - 實作「寵物點擊」互動：利用 `ZStack` 與 `asymmetric` 轉場動畫實作「友情值 +5」的浮動文字特效，並結合 `UIImpactFeedbackGenerator` 提供即時觸覺回饋。
    - 心情打卡橫向列表：使用 `ScrollView` 與 `Capsule` 造型按鈕，點擊後同步存入 `SwiftData` 並即時更新 UI。

---

## 🌿 階段二：正念暫停 (Mindful Pause)
### **2026-05-25 | 深度感官與動畫工程**
- **[06215aa] 森林系沉浸式系統**:
    - **技術內容**: **CoreHaptics** 高階觸覺引擎。
    - **實現細節**: 
        - 捨棄簡單的震動，改用 `CHHapticPattern` 實作「由弱至強」的漸變觸覺，精準對齊吸氣與吐氣的循環週期。
        - 實作流體背景動畫：透過複數 `Circle` 搭配 `blur` 與 `offset` 的持續性動畫，營造光影流動感。
        - 狀態機解耦：實作「3秒儀式感倒數」➡️「文字引導」➡️「呼吸光圈動畫」的自動化流程。
- **優化處**: 修正了切換 Tab 後計時器不停止的漏電問題，確保資源在視圖不可見時完全釋放。

---

## 🏛️ 階段三：回憶博物館 (Memory Museum)
### **2026-05-25 ~ 05-26 | 相簿智慧串接與情感內省**
- **[60ab489] 博物館動態流轉**:
    - **實現內容**: **PhotoKit** 全域導覽防禦系統。
    - **技術細節**: 使用 `localIdentifier` 作為唯一索引，解決第三方 App 無法存取 PHAsset 暫存的問題。引入「毛玻璃防溢出抽屜」，用於展示內省筆記，維持雜誌排版美學。
- **[2e4d0a7] 智慧回憶組合 (Smart Memory Collection)**:
    - **三層選片演算法**: 
        1. 【歷史上的今天】：推算去年同月照片。
        2. 【珍藏最愛】：若去年無照片，自動撈取 `smartAlbumFavorites`。
        3. 【保險鎖】：若相簿過空，強行顯示「最新加入照片」，徹底防範模擬器白屏。
    - **跨庫情感串接**: 實作 PhotoKit 與 SwiftData 的交叉查詢。當幻燈片播放到「曾寫過日記」的照片時，標題自動從「時光拾遺」轉變為溫暖的「重溫那天的感動」。

---

## 🤖 AI 智能整合 (AI Intelligence)
### **2026-05-25 | 雲端 LLM 介接**
- **技術內容**: **Google Generative AI (Gemini-1.5-flash)**。
- **實現細節**: 
    - 建立 `GeminiChatService` 異步管線。
    - **動態指令注入**: 每次開啟對話時，App 會主動將 `latestMood` (最新心情) 與 `petType` (當前寵物) 作為 System Prompt 餵給 AI，確保 AI 的回覆具備高度的同理心與連貫性。
    - 實作 `ChatSheetView` 互動介面，採用高級分段對話樣式。

---

## 💎 階段四：核心引擎與感知進化 (GlimmerCore & Sensory Evolution)
### **2026-06-02 | 底層架構解耦與雙側刺激實作**
- **GlimmerCoreEngine 本地框架建置**:
    - **技術內容**: 建立獨立的 Swift Package 用於處理底層演算與硬體通訊。
    - **實現細節**: 
        - 整合 **AudioKit**, **DynamicColor**, **SwiftDate** 等三方套件於底層引擎.
        - **GlimmerHealthManager**: 實作 HealthKit 異步查詢管線，精準捕捉 10 分鐘內的 HR (心率) 與 HRV (心率變異度) 數據。
        - **GlimmerWatchConnectManager**: 建立 WCSession 防禦性通訊機制，支援 iPhone 與 Apple Watch 的即時指令交換。
- **正念暫停 2.0 - 蝴蝶拍拍 (Butterfly Tap)**:
    - **實現內容**: 實作「雙側刺激」安撫系統。
    - **技術細節**: 
        - 擴展 `MindfulMode` 狀態機，支援「呼吸」與「蝴蝶拍拍」雙模式切換。
        - 實作 **Matched Geometry Effect** 模式切換器，達成流暢的 UI 轉場。
        - **跨裝置觸覺映射**: 在蝴蝶拍拍模式下，引擎會根據拍打週期同步發送 Haptic 指令至 Watch，並在 iPhone 端提供左右偏移的視覺震盪回饋。

---

## ⌚ WatchOS 療癒同步與蝴蝶拍拍實作 (WatchOS Integration)
### **2026-06-02 | 跨裝置感知同步與平台隔離工程**
- **WatchOS 核心構建**:
    - **技術內容**: 建立獨立的 WatchOS Target 並實作 WCSession 監聽機制。
    - **實現細節**: 
        - **WatchHapticReceiverManager**: 實作 `@MainActor` 標記的通訊管理員，精準接收 iPhone 的狀態切換 (`enterButterflyMode`) 與物理脈衝指令 (`butterflyTap`)。
        - **WatchMainView**: 實作雙模式 UI。`.idle` 模式顯示靜態微光；`.butterflyTap` 模式透過 `TimelineView` 與 `Canvas` 渲染高效能的動態水波紋光圈。
- **GlimmerCoreEngine 跨平台編譯防禦**:
    - **挑戰**: 遇到 AudioKit 在 watchOS 平台因 `AudioToolbox` 缺失導致的編譯錯誤。
    - **解決方案**: 
        - 優化 `Package.swift`：使用 `.when(platforms: [.iOS])` 限制 AudioKit 載入範圍。
        - 代碼級隔離：在底層引擎中全面導入 `#if os(iOS)` 與 `canImport(UIKit)` 條件編譯，確保手錶端編譯路徑 100% 乾淨。
- **專案結構優化**:
    - 解決了 Xcode 16 `PBXFileSystemSynchronizedRootGroup` 帶來的路徑衝突問題。
    - 補齊了手錶端必要的 `Info.plist` 與 `Entitlements` 配置。

---

## 🚀 未來展望 (Next Steps)
1. **Edge AI 影像分析**: 導入 **Vision 框架** 離線辨識相片內容，達成「看到寵物照片自動提問寵物話題」的智慧引導。
2. **視覺動效升級**: 提升寵物呼吸動畫的自然度，並加入更多粒子特效。
3. **數據統計與視覺化**: 建立長期心情軌跡圖表。

---
*本文件由 Gemini CLI 自動整理生成，持續紀錄 Glimmer 的成長路徑。*
