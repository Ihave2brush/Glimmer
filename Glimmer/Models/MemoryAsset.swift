//
//  MemoryAsset.swift
//  Glimmer
//
//  Created by Gemini on 2026/5/25.
//

import Foundation
import SwiftData

/// 「回憶博物館」核心資料模型，記錄使用者與相片連結的情感資產
@Model
final class MemoryAsset {
    /// 唯一識別碼（主鍵）
    @Attribute(.unique) var id: UUID
    
    /// 相簿識別碼：儲存 PHAsset 的 localIdentifier，避免儲存二進位原始數據以優化資料庫效能
    var photoIdentifier: String
    
    /// 使用者寫下的感恩與內省文字
    var reflectionText: String
    
    /// 系統當時提供的正向心理學科學化引導問題
    var promptQuestion: String
    
    /// 封存記憶的時間戳記
    var timestamp: Date

    /// 封存記憶時，小寵物當下的形態（例如：小水滴、小星火、小光芒）
    var petFormAtTime: String = "小水滴"
    
    /// 💡 新增：AI 對這段回憶的深度洞察或共情回應
    var aiInsight: String? = nil

    init(
        id: UUID = UUID(),
        photoIdentifier: String,
        reflectionText: String,
        promptQuestion: String,
        timestamp: Date = .now,
        petFormAtTime: String = "小水滴",
        aiInsight: String? = nil
    ) {
        self.id = id
        self.photoIdentifier = photoIdentifier
        self.reflectionText = reflectionText
        self.promptQuestion = promptQuestion
        self.timestamp = timestamp
        self.petFormAtTime = petFormAtTime
        self.aiInsight = aiInsight
    }
}
