# Glimmer: 心靈著陸與正向記憶系統

![Platform](https://img.shields.io/badge/Platform-iOS%2018%2B%20%7C%20watchOS%2011%2B-blue)
![Swift](https://img.shields.io/badge/Swift-6.0-orange)
![AI](https://img.shields.io/badge/AI-Gemini%202.5%20%7C%20Edge%20AI-green)

> **「讓科技成為溫暖的微光，陪你度過每一個情緒起伏的時刻。」**

Glimmer 是一款結合 **「混合式 AI 調度 (Hybrid AI)」** 與 **「跨裝置物理觸覺」** 的情感陪伴應用程式。它旨在透過日常的心情追蹤、基於多模態 AI 的回憶內省，以及創新的雙側刺激 (EMDR) 正念練習，幫助使用者建立穩定的心理韌性。

---

## ✨ 核心功能

### 1. 🕯️ AI 陪伴中心 (Daily Companion)
*   **靈動寵物交互**：結合 Lottie 動畫與 `PetState` 狀態機，實現具備成長性的擬人化陪伴。
*   **情緒座標打卡**：利用 SwiftData 記錄每日心情，並透過 AI 即時分析情感趨勢。
*   **主動介入機制**：當 Edge AI 偵測到極端負面情緒或深度危機意圖時，自動觸發 Gemini 深度療癒對話。

### 2. 🏛️ 回憶博物館 (Memory Museum)
*   **多模態回憶引導**：結合 Vision 框架與 Gemini 2.5 多模態能力，AI 能「看見」照片內容並結合當時的心情紀錄，問出最具共鳴感的內省問題。
*   **情感洞察封存**：系統會為每一段回憶生成專屬的「AI 洞察 (Insight)」，將珍貴的瞬間轉化為正向的情感資產。

### 3. 🦋 正念暫停 (Mindful Pause)
*   **蝴蝶拍拍 (Bilateral Stimulation)**：實作 EMDR 雙側刺激理論，透過 iPhone 與 Apple Watch 的毫秒級同步，交替產生物理觸覺反饋，安撫急性焦慮。
*   **感官同步呼吸**：4-7-8 節奏引導，結合 `CoreHaptics` 模擬氣流湧入感的漸變震動，達成視覺與觸覺的深度沉浸。

---

## 🛠️ 技術架構

### 混合式 AI 調度架構 (Hybrid AI Orchestration)
Glimmer 採用 **「本地感知 (Edge Sensing) + 雲端推理 (Reasoning)」** 的架構：
1.  **本地感知層 (Edge)**：
    *   `NLEmbedding` / `NLTagger`：毫秒級判定使用者意圖與情感極性。
    *   `Vision Framework`：本地提取相片物件標籤，確保隱私。
2.  **雲端推理層 (Cloud)**：
    *   **Gemini 2.5 Flash**：負責高頻日常互動與標籤分析。
    *   **Gemini 2.5 Pro**：針對 `Deep Crisis` 意圖載入深度療癒框架。

### 跨裝置通訊與同步
*   **雙軌冗餘通訊**：結合 `WCSession.sendMessage` (即時) 與 `transferUserInfo` (背景保障)，確保蝴蝶拍拍功能的穩定性。
*   **健康數據橋接**：整合 `HealthKit` 讀取 HRV (心率變異度) 並將心理狀態回寫至 Apple 健康 App。

---

## 🚀 快速開始

### 1. 取得 API Key
本專案使用 Google Gemini API。請前往 [Google AI Studio](https://aistudio.google.com/) 取得您的 API Key。

### 2. 設定專案
在專案根目錄建立 `Config.xcconfig` 文件，並填入您的 API Key：
```ini
GEMINI_API_KEY = YOUR_ACTUAL_API_KEY_HERE
```
*註：`Config.xcconfig` 已被加入 `.gitignore`，確保您的金鑰不會被上傳至 GitHub。*

### 3. 硬體要求
*   **iPhone**: iOS 18.0+
*   **Apple Watch**: watchOS 11.0+ (用於蝴蝶拍拍功能)

---

## 📦 使用框架 (SPM)
*   [GoogleGenerativeAI](https://github.com/google/generative-ai-swift)
*   [Lottie](https://github.com/airbnb/lottie-ios)
*   [SwiftDate](https://github.com/malcommac/SwiftDate)

---

## 🛡️ 隱私聲明
Glimmer 優先在本地處理敏感數據。相片標籤提取與情緒初步過濾均在裝置端完成。我們承諾不主動蒐集或儲存使用者的私密影像。

---

## 👥 團隊
**微光守護者 (Glimmer Guardians)**
讓每一份情緒，都能找到著陸的地方。
