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
        
        // 2. 決定使用的模型與指令注入
        let targetModel = (analysis.suggestedTier == .pro) ? proModel : flashModel
        guard let model = targetModel else {
            throw NSError(domain: "GeminiChatService", code: -1, userInfo: [NSLocalizedDescriptionKey: "AI 服務未就緒"])
        }
        
        // 3. 封裝上下文與標籤
        let moodContext = latestMood != nil ? "【使用者目前心情：\(latestMood!)】" : ""
        let analysisContext = "【本地 AI 偵測意圖：\(analysis.intent.rawValue) | 情感權重：\(analysis.sentimentScore)】"
        
        let prompt = """
        \(analysisContext)
        \(moodContext)
        [你目前的寵物形態：\(petType)]
        
        使用者對你說：\(message)
        """
        
        do {
            let response = try await model.generateContent(prompt)
            return response.text ?? "抱歉，我的思緒突然有些斷斷續續..."
        } catch {
            throw error
        }
    }
}
