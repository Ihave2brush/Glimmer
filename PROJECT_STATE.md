# Glimmer 專案狀態與技術指標報告

本文件旨在提供 Glimmer 專案當前的總體狀態快照，包含已實作的功能模組、Git 版本沿革，以及針對特定 9 項核心技術指標的實現方式與進度盤點。

---

## 1. 專案模組與功能現狀 (Current Features)

目前 Glimmer 專案已完成四大核心模組的開發與跨裝置整合：

1.  **日常陪伴 (Daily Companion)**
    *   提供個人化寵物（如兔子）互動介面。
    *   點擊寵物提供「友情值 +5」的漂浮動畫與即時物理震動回饋。
    *   心情打卡系統，支援水平滑動選擇情緒，並即時寫入本地資料庫。
2.  **正念暫停 (Mindful Pause)**
    *   **正念呼吸**：森林綠色系，結合 CoreHaptics 提供漸進式吸/吐氣的觸覺引導與流體光圈動畫。
    *   **蝴蝶拍拍**：深海藍色系，為環抱雙肩設計。左側由 iPhone 震動，右側由 Apple Watch 震動，達成精準的物理雙側刺激 (Bilateral Stimulation)。
3.  **回憶博物館 (Memory Museum)**
    *   打通 Apple 相簿 (PhotoKit) 權限，利用「智慧回憶組合」演算法撈取歷史上的今天或最愛照片。
    *   支援看圖寫下感恩日記，並將筆記與照片 ID 綁定存入本地。
    *   實作毛玻璃質感的動態抽屜，打造雜誌級的排版閱讀體驗。
4.  **AI 智能整合 (AI Chat)**
    *   內建 `GeminiChatService` 串接 Google Generative AI。
    *   動態上下文注入：AI 會根據使用者「最新打卡的心情」與「寵物類型」產生具備同理心的客製化回覆。

---

## 2. Git 版本更新歷程 (Git Update History)

以下為專案從初始化至今的關鍵 Git 提交紀錄（包含剛完成的 WatchOS 整合）：

*   **[368f4f8]** 2026-06-03 | `feat(haptics): implement high-intensity double-pulse feedback for Butterfly Tap` (實現 iPhone 強效雙重脈衝，對齊手錶心跳感)
*   **[56260fb]** 2026-06-02 | `feat: complete bilateral Butterfly Tap haptics and UI synchronization` (完成 WatchOS 雙側震動與藍色脈衝 UI 同步)
*   **[826470b]** 2026-06-02 | `feat: implement WatchOS Butterfly Tap foundation and GlimmerCoreEngine platform isolation` (建立 WatchOS 基礎與 GlimmerCoreEngine 平台防禦)
*   **[13bd8cc]** 2026-06-02 | `feat: implement GlimmerCoreEngine and expand Mindful Pause with Butterfly Tap mode` (建立底層引擎，擴充蝴蝶拍拍模式)
*   **[38ae3bc]** 2026-06-02 | `feat: implement defensive alert system and warm guidance logic` (實作防禦性警告彈窗與引導邏輯)
*   **[90a80e1]** 2026-05-26 | `Fix: 專案健康檢查與結構化優化`
*   **[2e4d0a7]** 2026-05-26 | `Feat: 智慧回憶組合情感升級與交互優化`
*   **[06215aa]** 2026-05-25 | `Feat: 階段二正念療癒全線竣工！實作 CoreHaptics 動態參數曲線...`
*   **[60ab489]** 2026-05-25 | `Feat: 階段三完美通車！實作全域 PhotoKit 路由防禦...`
*   **[8db8397]** 2026-05-25 | `Feat: 實作數據驅動 AI 對話閉環，整合心情記錄與動態上下文注入`
*   **[8f2794d]** 2026-05-25 | `Build: 完美通車！實作精準 .gitignore 隔離金鑰，全線打通 gemini...`
*   **[480229e]** 2026-05-24 | `Feat: 實作日常陪伴 View，整合 AppStorage 與多種 Binding UI 元件`
*   **[6cfccd3]** 2026-05-24 | `Feat: 完成專案重構，實作 SwiftData 模型與 TabView 導覽骨架`
*   **[f7568e8]** 2026-05-24 | `Feat: 建立 Glimmer SwiftData 核心持久化模型`
*   **[9916ff2]** 2026-05-24 | `Initial Commit`

---

## 3. 核心技術要求實現進度 (Technical Rubric Check)

### 01. Multiple pages, using sheet or fullScreenCover（多頁面切換與彈窗）
*   **完成進度：✅ 100%**
*   **實現方式**：
    *   使用 `TabView` 作為根目錄的導覽骨架 (`MainTabView`)。
    *   在日常陪伴頁面使用 `.sheet(isPresented:)` 呼叫出 `ChatSheetView` 進行 AI 互動。
    *   回憶博物館使用 `NavigationStack` 與 `NavigationLink` 進行照片的下鑽（Drill-down）詳情展示 (`MemoryDetailView`)。

### 02. State property（狀態屬性管理）
*   **完成進度：✅ 100%**
*   **實現方式**：
    *   大量使用 `@State` 控制視圖內部狀態（例如動畫的 `circleScale`, `auraOpacity`）。
    *   使用 `@StateObject` 管理類別級別的生命週期（如手錶端的 `WatchHapticReceiverManager`）。
    *   使用 `@Query` 從 SwiftData 自動拉取並監聽資料庫變化（如 `petStates`, `moodRecords`）。

### 03. Using Binding UI components（雙向綁定 UI 組件）
*   **完成進度：✅ 100%**
*   **實現方式**：
    *   在 `MindfulPauseView` 中接收 `@Binding var selectedTab: Int`，達成「當使用者滑走分頁時，自動停止背景呼吸計時器」的安全解耦邏輯。
    *   自訂的心情輸入元件、TextField 綁定，皆依賴 `@Binding` 將資料傳遞給父視圖。

### 04. Apple Foundation Models（Apple 原生基礎模型 / Edge AI）
*   **完成進度：✅ 100%**
*   **實現方式**：
    *   **Edge AI 影像感知**：整合 Apple **Vision 框架** 於本地執行 `VNClassifyImageRequest`。在不外流照片原始數據的前提下，提取高信心標籤。
    *   **語義空間分類**：利用 **NaturalLanguage (NLEmbedding)** 於本地端進行意圖分析，計算使用者的情緒座標，作為雲端 LLM 的前置過濾器。
    *   **時空對齊系統**：自動匹配照片拍攝日期與 SwiftData 心情軌跡，達成「具備回憶真實度」的 AI 互動。
    *   **混合分流調度 (Hybrid Routing)**：實現 Flash/Pro 雙軌模型根據本地感知結果動態切換的工業級管線。

### 05. Alert（全域錯誤與提示彈窗）
*   **完成進度：✅ 100%**
*   **實現方式**：
    *   實作了名為 `defensiveWatchAlert(petState:)` 的 View Extension。
    *   當 `GlimmerWatchConnectManager` 拋出連線失敗異常時，會觸發此 `.alert`，告知使用者 Apple Watch 藍牙中斷，並提供「前往系統設定」或「僅用手機靜心」的防禦性選項。

### 06. Animation（平滑流體動畫）
*   **完成進度：✅ 100%**
*   **實現方式**：
    *   **Matched Geometry Effect**：在 `MindfulPauseView` 的頂部模式選擇器中，使用此技術達成膠囊背景平滑滑動切換的效果。
    *   **TimelineView + Canvas**：在視覺渲染上，使用高幀率畫布繪製流體波紋。
    *   **Spring 動畫**：手機與手錶端的藍色脈衝皆採用 `.spring(response: 0.25, dampingFraction: 0.5)`，精準模擬心跳跳動的高響應物理彈性。

### 07. Install third-party packages using SPM（透過 SPM 導入第三方套件）
*   **完成進度：✅ 100%**
*   **實現方式**：
    *   建立本地框架 `GlimmerCoreEngine`，並透過 Swift Package Manager 導入了多個工業級套件：
        *   `generative-ai-swift`：Google 官方 Gemini 套件。
        *   `AudioKit`：進階音訊處理（已透過 `.when(platforms: [.iOS])` 解決 WatchOS 平台衝突）。
        *   `SwiftDate` & `DynamicColor`：強化日期運算與色彩漸變。

### 08. Data persistence, such as AppStorage（資料持久化儲存）
*   **完成進度：✅ 100%**
*   **實現方式**：
    *   **@AppStorage**：用於儲存使用者的暱稱 (`userName`) 與選擇的寵物類型 (`petType`)，提供即時的偏好讀取。
    *   **SwiftData**：全面取代 CoreData，作為 App 的持久化大腦，高效存儲時間序列資料（心情標記、長篇內省日記）。

### 09. Techniques not taught in class（課堂外未教授的高階技術）
*   **完成進度：✅ 100% (深度實作)**
*   **實現方式**：
    1.  **WatchConnectivity 雙向感知同步**：透過 `WCSession` 打通 iPhone 與 Watch 之間的溝通。實作 `transferUserInfo` 作為背景預熱喚醒機制。
    2.  **HKWorkoutSession 背景駐留**：申請 HealthKit 體能訓練權限，讓手錶端 App 在背景與黑屏狀態下，仍能合法存活並執行震動。
    3.  **CoreHaptics 進階觸覺設計**：不使用普通的震動，而是編寫 `CHHapticPattern` 達成「漸強漸弱」的呼吸模擬，以及「高強度雙重脈衝」的心跳模擬，讓 iPhone 與 Watch 的物理感官完全同步。
    4.  **跨庫整合架構 (PhotoKit + SwiftData)**：解決沙盒限制，僅儲存相片的 `localIdentifier` 於資料庫，並在渲染時動態透過 PhotoKit 查回原圖，大幅節省儲存空間。
    5.  **本地模組化 (Local Swift Packages)**：將底層邏輯抽離成 `GlimmerCoreEngine`，實作平台隔離與關注點分離 (SoC)。
