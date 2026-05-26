//
//  MemoryCollection.swift
//  Glimmer
//
//  Created by Gemini on 2026/5/26.
//

import Foundation
import SwiftData

/// 智慧回憶組合模型：用於持久化一整組照片故事
@Model
final class MemoryCollection {
    @Attribute(.unique) var id: UUID
    var title: String
    var photoIdentifiers: [String] // 僅儲存 PHAsset 的 localIdentifier
    var reflectionNote: String
    var creationDate: Date
    
    init(id: UUID = UUID(), title: String, photoIdentifiers: [String], reflectionNote: String = "", creationDate: Date = Date()) {
        self.id = id
        self.title = title
        self.photoIdentifiers = photoIdentifiers
        self.reflectionNote = reflectionNote
        self.creationDate = creationDate
    }
}
