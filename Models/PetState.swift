//
//  PetState.swift
//  Glimmer
//

import Foundation
import SwiftData

@Model
final class PetState {
    var currentLevel: Int
    var friendshipPoints: Int
    var lastInteractionTime: Date
    
    init(currentLevel: Int = 1, 
         friendshipPoints: Int = 0, 
         lastInteractionTime: Date = .now) {
        self.currentLevel = currentLevel
        self.friendshipPoints = friendshipPoints
        self.lastInteractionTime = lastInteractionTime
    }
}
