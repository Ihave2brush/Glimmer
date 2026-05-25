//
//  PetState.swift
//  Glimmer
//

import Foundation
import SwiftData

@Model
final class PetState {
    var currentLevel: Int
    var petType: String // 新增：寵物形態，如「幼年期」、「成長期」
    var friendshipPoints: Int
    var lastInteractionTime: Date
    
    init(currentLevel: Int = 1, 
         petType: String = "初生小精靈",
         friendshipPoints: Int = 0, 
         lastInteractionTime: Date = .now) {
        self.currentLevel = currentLevel
        self.petType = petType
        self.friendshipPoints = friendshipPoints
        self.lastInteractionTime = lastInteractionTime
    }
}
