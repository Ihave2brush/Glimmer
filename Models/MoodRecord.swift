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
    var emotionScore: Double
    var notes: String
    
    // Relationship: One mood record can optionally be associated with one memory asset
    @Relationship(deleteRule: .nullify, inverse: \MemoryAsset.moodRecord)
    var memoryAsset: MemoryAsset?
    
    init(id: UUID = UUID(), timestamp: Date = .now, emotionScore: Double, notes: String = "") {
        self.id = id
        self.timestamp = timestamp
        self.emotionScore = emotionScore
        self.notes = notes
    }
}
