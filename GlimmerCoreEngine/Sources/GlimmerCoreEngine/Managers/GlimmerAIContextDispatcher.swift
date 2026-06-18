import Foundation
import GoogleGenerativeAI
import NaturalLanguage
import Vision
import UIKit

/// 定義 AI 輸入分析結果
public struct GlimmerInputAnalysis {
    public enum ModelTier { case flash, pro }
    public enum IntentCategory: String {
        case casual = "日常閒聊"
        case workStress = "職場與學業壓力"
        case emotionalStruggle = "情感與人際挫折"
        case deepCrisis = "存在危機與深層情緒"
    }
    
    public let sentimentScore: Double // -1.0 到 1.0
    public let intent: IntentCategory
    public let suggestedTier: ModelTier
    public let keyEmotions: [String]
}

/// 混合式 AI 分流調度器：實現本地感知 (Sensing) 與雲端模型調度 (Routing)
@MainActor
public final class GlimmerAIContextDispatcher {
    public static let shared = GlimmerAIContextDispatcher()
    
    private var flashModel: GenerativeModel?
    private var proModel: GenerativeModel?
    
    // 💡 延遲載入語義嵌入引擎
    private var _embedding: Any? = nil
    private var embedding: NLEmbedding? {
        if let emb = _embedding as? NLEmbedding { return emb }
        let emb = NLEmbedding.sentenceEmbedding(for: .simplifiedChinese) ?? NLEmbedding.sentenceEmbedding(for: .traditionalChinese)
        _embedding = emb
        return emb
    }
    
    private init() {
        setupModels()
    }
    
    private func setupModels() {
        let configKey = Bundle.main.object(forInfoDictionaryKey: "GeminiAPIKey") as? String ?? ""
        if configKey.isEmpty || configKey.hasPrefix("$") { return }
        
        self.flashModel = GenerativeModel(name: "gemini-2.5-flash", apiKey: configKey)
        self.proModel = GenerativeModel(name: "gemini-2.5-pro", apiKey: configKey)
    }
    
    /// 核心感知管線：分析使用者輸入並決定對應的模型與深度
    public func analyzeInput(userInput: String) -> GlimmerInputAnalysis {
        let tagger = NLTagger(tagSchemes: [.sentimentScore])
        tagger.string = userInput
        
        let (sentimentTag, _) = tagger.tag(at: userInput.startIndex, unit: .paragraph, scheme: .sentimentScore)
        let sentimentScore = Double(sentimentTag?.rawValue ?? "0") ?? 0
        
        let intent = determineIntent(for: userInput, sentimentScore: sentimentScore)
        
        let isHighIntensity = sentimentScore < -0.85 || sentimentScore > 0.95
        let isComplexTopic = (intent == .deepCrisis || intent == .emotionalStruggle) && userInput.count > 60
        
        let suggestedTier: GlimmerInputAnalysis.ModelTier = (isHighIntensity || isComplexTopic || userInput.count > 150) ? .pro : .flash
        
        return GlimmerInputAnalysis(
            sentimentScore: sentimentScore,
            intent: intent,
            suggestedTier: suggestedTier,
            keyEmotions: extractEmotionalKeywords(from: userInput)
        )
    }
    
    private func determineIntent(for input: String, sentimentScore: Double) -> GlimmerInputAnalysis.IntentCategory {
        let casualKeywords = ["下雨", "天氣", "太陽", "熱", "冷", "吃飯", "睡覺"]
        if casualKeywords.contains(where: { input.contains($0) }) { return .casual }

        guard let embedding = embedding else { return .casual }
        
        let categories: [GlimmerInputAnalysis.IntentCategory: [String]] = [
            .workStress: ["工作好累", "考試壓力", "老闆很煩", "學業焦慮", "開會", "報告", "加班"],
            .emotionalStruggle: ["吵架", "分手", "孤單", "沒人懂我", "難過", "朋友", "背叛"],
            .deepCrisis: ["生存意義", "絕望", "沒救了", "崩潰", "想不開", "黑暗", "終點"]
        ]
        
        var bestCategory: GlimmerInputAnalysis.IntentCategory = .casual
        var minDistance: Double = Double.greatestFiniteMagnitude
        
        for (category, samples) in categories {
            for sample in samples {
                let dist = embedding.distance(between: input, and: sample)
                if dist < minDistance {
                    minDistance = dist
                    bestCategory = category
                }
            }
        }
        
        if minDistance > 1.15 {
            return sentimentScore < -0.9 ? .deepCrisis : .casual
        }
        
        return bestCategory
    }
    
    private func extractEmotionalKeywords(from input: String) -> [String] {
        let keywords = ["累", "煩", "痛", "怕", "憂", "傷", "暖", "幸"]
        return keywords.filter { input.contains($0) }
    }
    
    // MARK: - 影像辨識診斷強化版
    
    public func extractImageLabels(from uiImage: UIImage) async throws -> [String] {
        // 🚩 顯眼日誌
        print("----------------------------------------")
        print("🌀 [GlimmerAI] 開始本地辨識流程...")
        
        return try await Task.detached(priority: .userInitiated) {
            guard let cgImage = uiImage.cgImage else { 
                print("❌ [GlimmerAI] 影像轉換失敗")
                return [] 
            }
            
            return try await withCheckedThrowingContinuation { continuation in
                var hasResumed = false
                
                let request = VNClassifyImageRequest { request, error in
                    if hasResumed { return }
                    
                let results = request.results as? [VNClassificationObservation] ?? []
                
                // 💡 幻覺黑名單：針對容易誤判的「天體類」標籤設定極高門檻
                let hallucinationBlacklist = ["moon", "night sky", "celestial body", "star", "space"]
                
                // 💡 實機測試模式：恢復嚴謹門檻 0.5
                let baseThreshold: Float = 0.5
                
                let filteredResults = results.filter { obs in
                    let label = obs.identifier.lowercased()
                    // 如果在黑名單中，信心必須超過 0.8 才採用
                    if hallucinationBlacklist.contains(where: { label.contains($0) }) {
                        return obs.confidence > 0.8
                    }
                    return obs.confidence > baseThreshold
                }
                
                let tags = filteredResults.prefix(5).map { $0.identifier.replacingOccurrences(of: "_", with: " ") }
                
                let logDetails = filteredResults.prefix(5).map { "\($0.identifier)(\(Int($0.confidence * 100))%)" }.joined(separator: ", ")
                print("👁️ [GlimmerAI] 辨識完成！門檻模式：\(tags.isEmpty ? "（無）" : logDetails)")
                print("----------------------------------------")
                    
                    hasResumed = true
                    continuation.resume(returning: tags)
                }
                
                #if targetEnvironment(simulator)
                request.usesCPUOnly = true
                #endif
                
                let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
                do {
                    try handler.perform([request])
                } catch {
                    if !hasResumed {
                        hasResumed = true
                        continuation.resume(returning: [])
                    }
                }
            }
        }.value
    }
    
    public func generateMuseumQuestion(image: UIImage?, tags: [String], historyMood: String?) async -> String {
        guard let model = flashModel else { return "看著這張照片，你當時想起了什麼樣的溫暖瞬間呢？" }

        let moodInfo = historyMood ?? "平穩"
        let tagContext = tags.isEmpty ? "" : "（影像標籤：\(tags.joined(separator: ", "))）"
        
        // 💡 構建多模態 Prompt
        let prompt = """
        任務：回憶引導。
        當時背景：使用者在 \(moodInfo) 的心境下留下了這張照片。\(tagContext)
        指令：請根據影像內容與當時心境，問一個溫暖、具啟發性且像朋友般的內省問題。
        限制：25字內，繁體中文，避免說教。
        """
        
        do {
            let response: GenerateContentResponse
            if let uiImage = image {
                // 🚀 執行多模態請求
                response = try await model.generateContent(uiImage, prompt)
            } else {
                response = try await model.generateContent(prompt)
            }
            return response.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "這段回憶為你帶來了什麼？"
        } catch {
            print("❌ [GlimmerAI] 多模態問題生成失敗: \(error.localizedDescription)")
            return "看著這張照片，你當時想起了什麼樣的溫暖瞬間呢？"
        }
    }
    
    /// 💡 新增：針對使用者的回憶內省內容，生成深度共情洞察 (回傳給 Gemini 分析)
    public func generateReflectionInsight(reflection: String, mood: String?) async -> String {
        guard let model = flashModel else { return "" }
        
        let prompt = """
        任務：情感共鳴。
        使用者回憶內省：\"\(reflection)\"
        當時背景心情：\(mood ?? "未知")
        指令：請以「心靈陪伴小精靈」的身份，對這段回憶給予一句極短的情感回應或祝福。
        限制：20字內，充滿靈氣與溫度，繁體中文。
        """
        
        do {
            let response = try await model.generateContent(prompt)
            return response.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        } catch {
            return ""
        }
    }
}
