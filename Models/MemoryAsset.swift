//
//  MemoryAsset.swift
//  Glimmer
//

import Foundation
import SwiftData

@Model
final class MemoryAsset {
    @Attribute(.unique) var id: UUID
    var timestamp: Date
    var associatedLocalIdentifier: String
    var reflectionText: String
    var positivePromptQuestion: String
    
    // Relationship: Link back to MoodRecord
    var moodRecord: MoodRecord?
    
    init(id: UUID = UUID(), 
         timestamp: Date = .now, 
         associatedLocalIdentifier: String, 
         reflectionText: String = "", 
         positivePromptQuestion: String = "") {
        self.id = id
        self.timestamp = timestamp
        self.associatedLocalIdentifier = associatedLocalIdentifier
        self.reflectionText = reflectionText
        self.positivePromptQuestion = positivePromptQuestion
    }
}
