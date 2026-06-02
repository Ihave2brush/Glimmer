//
//  MainTabView.swift
//  Glimmer
//

import SwiftUI
import SwiftData

struct MainTabView: View {
    @State private var selectedTab = 0
    @Query private var petStates: [PetState]
    
    var body: some View {
        TabView(selection: $selectedTab) {
            CompanionView(selectedTab: $selectedTab)
                .tabItem {
                    Label("日常陪伴", systemImage: "heart.fill")
                }
                .tag(0)
            
            // 注入 selectedTab 狀態，讓正念視圖能自主安全退出並導航回主頁
            MindfulPauseView(selectedTab: $selectedTab)
                .tabItem {
                    Label("正念暫停", systemImage: "leaf.fill")
                }
                .tag(1)
            
            MemoryMuseumGalleryView()
                .tabItem {
                    Label("回憶博物館", systemImage: "photo.on.rectangle.angled")
                }
                .tag(2)
        }
        .tint(.accentColor)
        .onAppear {
            print("📱 [MainTabView] 已載入，當前 PetState 數量: \(petStates.count)")
        }
    }
}

#Preview {
    MainTabView()
}
