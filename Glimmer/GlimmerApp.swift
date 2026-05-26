//
//  GlimmerApp.swift
//  Glimmer
//
//  Created by Kimi on 2026/5/24.
//

import SwiftUI
import SwiftData

@main
struct GlimmerApp: App {
    // 初始化通知管理員
    @StateObject private var notificationManager = NotificationManager.shared
    
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .onAppear {
                    // 啟動時請求通知權限
                    notificationManager.requestAuthorization()
                }
        }
        // 配置 SwiftData ModelContainer
        .modelContainer(for: [MoodRecord.self, MemoryAsset.self, PetState.self, MemoryCollection.self])
    }
}
