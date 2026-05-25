//
//  MoodRecord.swift
//  Glimmer
//

import Foundation
import SwiftData

@Model
final class MoodRecord {
    @Attribute(.unique) var id: UUID
    var timestamp: Date
    var moodType: String // 新增：情緒標籤，如「焦慮」、「快樂」
    var emotionScore: Double
    var notes: String
    
    init(id: UUID = UUID(), 
         timestamp: Date = .now, 
         moodType: String = "一般", 
         emotionScore: Double = 0.5, 
         notes: String = "") {
        self.id = id
        self.timestamp = timestamp
        self.moodType = moodType
        self.emotionScore = emotionScore
        self.notes = notes
    }
}
