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
        // 1. 從 Info.plist 讀取經由 .xcconfig 注入的 API Key
        let configKey = Bundle.main.object(forInfoDictionaryKey: "GeminiAPIKey") as? String ?? ""
        
        // 2. 資安與符號防禦：確保金鑰已正確解析
        // 檢查是否為空，或是否仍為原始的 $(GEMINI_API_KEY) 符號
        if configKey.isEmpty || configKey.hasPrefix("$") {
            print("⚠️ 警告：Info.plist 尚未成功解析 .xcconfig 變數。")
            print("💡 請確認 Xcode PROJECT 設定中的 'Configurations' 已正確連結對應的 .xcconfig 檔案。")
            self.model = nil
            return
        }
        
        let systemInstruction = """
        你是一款名為 Glimmer App 裡溫柔、擬人化的心靈傾聽小精靈。
        你的目標是引導高壓學生與現代工作者抒發情緒。
        請絕對不要說教、不要給予繁複的條列式建議。
        請用極具同理心、溫暖、精簡且口語的繁體中文（台灣）進行回覆，
        字數嚴格控制在 30-80 字以內，引導使用者繼續傾訴或放鬆。
        """
        
        // 3. 初始化最基礎、完全免費的模型：gemini-1.5-flash
        self.model = GenerativeModel(
            name: "gemini-2.5-flash",
            apiKey: configKey,
            systemInstruction: ModelContent(role: "system", parts: [.text(systemInstruction)])
        )
    }
    
    /// 發送訊息並獲取回覆（純網路 Request-Response 模式）
    func sendMessage(_ message: String) async throws -> String {
        // 檢查模型是否初始化成功（防禦金鑰讀取失敗的情況）
        guard let model = model else {
            throw NSError(domain: "GeminiChatService",
                          code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "API 金鑰配置無效，請檢查 .xcconfig 設定。"])
        }
        
        isProcessing = true
        defer { isProcessing = false }
        
        do {
            // 維持最穩健的單次請求模式，不建立 Session
            let response = try await model.generateContent(message)
            
            guard let text = response.text else {
                return "抱歉，我現在思緒有點亂，能請你再說一次嗎？"
            }
            
            return text
        } catch {
            print("❌ Gemini API Error: \(error.localizedDescription)")
            throw error
        }
    }
}
