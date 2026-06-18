//
//  GeminiChatService.swift
//  Glimmer
//

import Foundation
import Combine
import GlimmerCoreEngine
@preconcurrency import GoogleGenerativeAI

@MainActor
final class GeminiChatService: ObservableObject {
    @Published var isProcessing: Bool = false
    
    private var flashModel: GenerativeModel?
    private var proModel: GenerativeModel?
    
    init() {
        let configKey = Bundle.main.object(forInfoDictionaryKey: "GeminiAPIKey") as? String ?? ""
        if configKey.isEmpty || configKey.hasPrefix("$") { return }
        
        setupModels(apiKey: configKey)
    }
    
    private func setupModels(apiKey: String) {
        // 基礎陪伴模型：輕快、像摯友，移除括號內的動作描寫
        self.flashModel = GenerativeModel(
            name: "gemini-2.5-flash",
            apiKey: apiKey,
            systemInstruction: ModelContent(role: "system", parts: [.text("""
                你是一款溫柔、精簡的擬人化小精靈。
                對待日常閒聊請保持輕快、簡潔，回覆控制在 30-50 字以內。
                不要使用括號 () 描述動作，直接用語句表達同理心。
                """)])
        )
        
        // 深度療癒模型：專業同理、CBT 引導
        self.proModel = GenerativeModel(
            name: "gemini-2.5-pro",
            apiKey: apiKey,
            systemInstruction: ModelContent(role: "system", parts: [.text("""
                你是一位具備深度同理心與 CBT 認知行為治療背景的心靈導師。
                請根據使用者的敘述深度來調整回覆長度。
                對於深刻的痛苦，提供 200 字左右的長文回應。
                適度使用括號 () 描述溫馨的互動動作（如：輕輕摸摸頭），但不要過度，保持專業溫度。
                深入傾聽，不給建議，引導使用者重新看見內在價值。
                """)])
        )
    }
    
    func analyzeAndSendMessage(
        _ message: String,
        latestMood: String? = nil,
        petType: String = "初生小精靈"
    ) async throws -> String {
        isProcessing = true
        defer { isProcessing = false }
        
        // 1. 調用本地感知引擎進行預處理
        let analysis = GlimmerAIContextDispatcher.shared.analyzeInput(userInput: message)
        
        // 2. 決定使用的優先模型
        let primaryTier = analysis.suggestedTier
        let moodContext = latestMood != nil ? "【使用者目前心情：\(latestMood!)】" : ""
        let analysisContext = "【本地 AI 偵測意圖：\(analysis.intent.rawValue) | 情感權重：\(analysis.sentimentScore)】"
        
        let prompt = """
        \(analysisContext)
        \(moodContext)
        [你目前的寵物形態：\(petType)]
        
        使用者對你說：\(message)
        """
        
        // 3. 執行帶有重試與降級邏輯的發送管線
        return await performResilientRequest(prompt: prompt, primaryTier: primaryTier, analysis: analysis)
    }
    
    /// 實作具備容錯能力的請求管線：重試 -> 降級 -> 本地預案
    private func performResilientRequest(
        prompt: String,
        primaryTier: GlimmerInputAnalysis.ModelTier,
        analysis: GlimmerInputAnalysis
    ) async -> String {
        let maxRetries = 1
        var currentAttempt = 0
        
        // 優先嘗試
        while currentAttempt <= maxRetries {
            do {
                let model = (primaryTier == .pro && currentAttempt == 0) ? proModel : flashModel
                guard let activeModel = model else { break }
                
                let response = try await activeModel.generateContent(prompt)
                if let text = response.text { return text }
            } catch {
                let nsError = error as NSError
                // 檢查是否為 503 (Service Unavailable / High Demand)
                let is503 = nsError.domain.contains("GoogleGenerativeAI") && nsError.code == 503
                
                if is503 {
                    print("⚠️ [GeminiService] 偵測到 503 繁忙 (嘗試 \(currentAttempt + 1)/\(maxRetries + 1))")
                    currentAttempt += 1
                    if currentAttempt <= maxRetries {
                        // 稍微等待後重試
                        try? await Task.sleep(nanoseconds: 500_000_000) // 0.5s
                        continue
                    }
                } else {
                    // 非 503 錯誤，直接跳出嘗試進入本地預案
                    print("❌ [GeminiService] 非預期錯誤: \(error.localizedDescription)")
                    break
                }
            }
        }
        
        // 4. 本地回覆預案 (Local Fallback)
        return generateLocalFallbackResponse(analysis: analysis)
    }
    
    private func generateLocalFallbackResponse(analysis: GlimmerInputAnalysis) -> String {
        print("🕯️ [GeminiService] 啟動本地同理心預案...")
        let intent = analysis.intent
        
        switch intent {
        case .casual:
            return "小精靈現在感應有點微弱，但我一直都在喔！剛才說的我都聽到了，等我恢復體力再跟你多聊聊好嗎？"
        case .workStress, .emotionalStruggle:
            return "感應到你現在可能有些辛苦... 我現在的連線有些斷斷續續，沒辦法給你完整的建議，但請記得你已經做得很好了。要不要先點擊「正念暫停」陪我呼吸一下？"
        case .deepCrisis:
            return "這些話聽起來很沉重，我好希望現在能給你一個擁抱。雖然雲端小精靈暫時斷線了，但這裡的寧靜會一直陪著你。請試著跟著正念模式放鬆，我們慢慢來。"
        }
    }
}
