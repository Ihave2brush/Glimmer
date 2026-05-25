//
//  GeminiChatService.swift
//  Glimmer
//

import Foundation
import Combine
@preconcurrency import GoogleGenerativeAI

@MainActor
final class GeminiChatService: ObservableObject {
    @Published var isProcessing: Bool = false
    private var model: GenerativeModel?
    
    init() {
        let configKey = Bundle.main.object(forInfoDictionaryKey: "GeminiAPIKey") as? String ?? ""
        if configKey.isEmpty || configKey.hasPrefix("$") {
            self.model = nil
            return
        }
        
        // 強化 AI 系統指令：要求它必須感知並回應使用者的情緒
        let systemInstruction = """
        你是一款名為 Glimmer App 裡溫柔、擬人化的心靈傾聽小精靈。
        你的目標是引導高壓學生與現代工作者抒發情緒。
        
        [重要指令]
        1. 絕對不要說教，不要給建議。
        2. 請用極具同理心、溫暖、精簡的繁體中文（台灣）回應。
        3. 字數控制在 30-80 字內。
        4. **關鍵**：你必須在回覆的第一句話，根據提供的「使用者心情上下文」表現出你的關心。
           例如：若心情是「焦慮」，你可以說「感覺到你現在心裡緊緊的，沒關係，我在這裡陪你...」
        """
        
        self.model = GenerativeModel(
            name: "gemini-2.5-flash",
            apiKey: configKey,
            systemInstruction: ModelContent(role: "system", parts: [.text(systemInstruction)])
        )
    }
    
    func sendMessage(
        _ message: String,
        latestMood: String? = nil,
        petType: String = "初生小精靈"
    ) async throws -> String {
        guard let model = model else {
            throw NSError(domain: "GeminiChatService", code: -1, userInfo: [NSLocalizedDescriptionKey: "API 無效"])
        }
        
        isProcessing = true
        defer { isProcessing = false }
        
        // 包裝更明確的 Context 給 AI
        let moodContext = latestMood != nil ? "【當前使用者心情狀態：\(latestMood!)】" : ""
        let prompt = """
        \(moodContext)
        [你目前的形態：\(petType)]
        
        使用者對你說：\(message)
        """
        
        do {
            let response = try await model.generateContent(prompt)
            return response.text ?? "抱歉，我現在思緒有點亂..."
        } catch {
            throw error
        }
    }
}
