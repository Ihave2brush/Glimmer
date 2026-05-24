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
    
    init(id: UUID = UUID(), timestamp: Date = .now, emotionScore: Double, notes: String = "") {
        self.id = id
        self.timestamp = timestamp
        self.emotionScore = emotionScore
        self.notes = notes
    }
}
