//
//  PetState.swift
//  Glimmer
//

import Foundation
import SwiftData

@Model
final class PetState {
    var currentLevel: Int
    var petType: String = "初生小精靈" // 為屬性宣告提供預設值以利遷移
    var friendshipPoints: Int
    var lastInteractionTime: Date
    
    // MARK: - Defensive UI States (Transient)
    @Transient var showNetworkErrorAlert = false
    @Transient var showWatchDisconnectedAlert = false
    @Transient var showPhotoPermissionAlert = false
    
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
