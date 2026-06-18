# Glimmer 技術架構規範：深度解析篇

本文件詳述 Glimmer 專案中的 AI 協作架構、核心功能模組的演算法實作，以及 iPhone 與 Apple Watch 之間的硬體協調細節。

---

## 一、 混合式 AI 調度架構 (Hybrid AI Orchestration)

Glimmer 採用 **「本地感知 (Sensing) + 雲端推理 (Reasoning)」** 的雙層架構，而「回憶博物館」的多模態流程則是此架構最完整的體現。

### 1.1 本地感知層 (Edge Sensing Layer)
在數據上雲之前，系統透過 `GlimmerCoreEngine` 執行三道過濾程序：
*   **語義空間映射 (Semantic Mapping)：** 利用 `NLEmbedding` 將輸入轉換為向量，計算其與意圖節點（如：職場壓力、深度危機）的相似度，實現毫秒級的分流判定。
*   **情緒極性監測 (Sentiment Polarity)：** 透過 `NLTagger` 的 `sentimentScore` 量化情緒強度。
*   **多模態預處理 (Multimodal Pre-processing)：** 利用 `Vision Framework` 在本地提取物件標籤。
    *   **角色：** 作為「感知層」，它負責初步識別場景（如：海邊、家人），並透過 `hallucinationBlacklist` 過濾不穩定標籤，為雲端提供高品質的上下文參數。

### 1.2 雲端推理與多模態增強 (Cloud Reasoning & Multimodal Augmentation)
根據本地感知結果，`GeminiChatService` 執行雙軌任務：
*   **動態模型分流：** 
    *   **Gemini 2.5 Flash：** 處理高頻率互動。
    *   **Gemini 2.5 Pro：** 針對 `deepCrisis` 意圖載入深度療癒框架。
*   **多模態理解 (Multimodal Loop)：** 在「回憶博物館」中，系統會將 **本地 Vision 標籤 + 歷史心情資料 + UIImage 原始數據** 同步送往 Gemini。這使 AI 能在理解「照片中有什麼」的同時，感應到照片的「情感氛圍」。

### 1.3 情感閉環：回傳與共鳴 (Feedback Resonance)
這是混合架構的最後一環：當使用者完成內容後，系統將文字**再次回傳 (Feedback)** 給雲端進行共鳴分析。這種「感知 -> 生成 -> 反饋 -> 封存」的循環，確保了 AI 不僅是工具，而是具備長期記憶與情感連續性的陪伴精靈。

---

## 二、 核心模組技術實作 (Core Functional Modules)

### 2.1 AI 陪伴中心 (Companion Center)
*   **SwiftData 反應式儲存：** 利用 `@Query` 實作資料流的自動響應。
*   **擬人化交互：** 結合呼吸動畫與 `UIImpactFeedbackGenerator` 模擬生物體觸感。

### 2.2 回憶博物館 (Memory Museum)
*   **多模態引導技術：** 實現 1.2 節所述之多模態增強流程，針對影像內容自動生成啟發式提問。
*   **情感洞察封存：** 將 1.3 節生成的「AI 洞察」與回憶一同存入 `MemoryAsset`。
*   **非同步影像管線：** 封裝 `PHImageManager` 實作 60 FPS 的流暢輪播與預加載。

### 2.3 正念暫停 (Mindful Pause) — 雙軌療癒系統
本模組結合視覺、觸覺與跨裝置同步技術：

#### **A. 正念呼吸 (Mindful Breathing)**
*   **CoreHaptics 漸層路徑：** 透過 `CHHapticParameterCurve` 精確模擬氣流的湧入與消散感。
*   **4-7-8 節奏同步：** 視覺光圈與觸覺事件在毫秒級精度下嚴格同步。

#### **B. 蝴蝶拍拍 (Butterfly Tap - 雙側刺激)**
*   **EMDR 技術實作：** 基於雙側交替刺激理論，透過跨裝置通訊驅動 Apple Watch 震動。
*   **跨裝置連動模式：** 詳細通訊協議請參閱第三章。

---

## 三、 跨裝置同步協定：iPhone 與 Apple Watch 的協作模式

Glimmer 的「蝴蝶拍拍 (Bilateral Stimulation)」功能高度依賴 iPhone 與 Apple Watch 之間的毫秒級同步。以下是其底層通訊與同步模式的詳細解析。

### 3.1 雙軌韌性通訊路徑 (Dual-Path Resilience)
我們透過 `GlimmerWatchConnectManager` 實作了一套具備自我修復能力的通訊機制，以解決手錶 App 可能未開啟或處於背景的問題：

*   **即時路徑 (Immediate Messaging - `sendMessage`)：**
    *   **場景：** 當手錶 App 正處於前台活躍狀態（`isReachable` 為 true）時使用。
    *   **優點：** 低延遲（< 50ms），確保 iPhone 的螢幕閃爍與手錶的震動達到肉眼無法察覺的同步。
*   **持久路徑 (Background Queue - `transferUserInfo`)：**
    *   **場景：** 當即時通訊失敗或 `isReachable` 為 false 時自動降級調用。
    *   **優點：** 由 iOS 系統層級管理傳輸佇列，保證訊息在手錶 App 下次啟動或背景被喚醒時「絕對送達」。
    *   **容錯邏輯：** 在 `triggerBilateralHapticStimulation` 方法中，系統會同時嘗試兩者或在即時發送失敗後立即補發 UserInfo。

### 3.2 狀態機同步與預喚醒機制
為了確保用戶點擊「開始」時手錶能即時回應，系統實作了階段性的喚醒策略：

1.  **預熱階段 (Warm-up)：** 在 iPhone 進入 3 秒倒數計時時，發送預處理訊息觸發系統喚醒手錶端 App 進入預備狀態。
2.  **時鐘對齊 (Clock Alignment)：** 每次指令皆附帶 `timestamp`。手錶端收到後會計算傳輸延遲，並在適當的物理時鐘週期觸發震動。
3.  **會話管理 (Session Management)：** 透過 `WCSessionDelegate` 監聽狀態變化，並提供防禦性彈窗提醒。

### 3.3 雙側觸覺補償演算法 (Bilateral Compensation)
在「蝴蝶拍拍」模式下，觸覺反饋在兩台裝置間交替進行：

*   **iPhone (主控端)：** 當 `cycle` 為 0.0 時，驅動 iPhone 本地播放左側震動脈衝。
*   **Apple Watch (受控端)：** 接收到 `cycle: 0.5` 指令後，驅動手錶 Taptic Engine 播放右側震動。
*   **設計目標：** 透過交替刺激與同步的視覺誘導，達成 EMDR 理論下的神經系統安撫效果。
