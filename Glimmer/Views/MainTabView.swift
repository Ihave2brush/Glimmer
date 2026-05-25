//
//  MainTabView.swift
//  Glimmer
//

import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            CompanionView()
                .tabItem {
                    Label("日常陪伴", systemImage: "heart.fill")
                }
                .tag(0)
            
            MindfulPauseView()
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
    }
}

struct MindfulPauseView: View {
    var body: some View {
        NavigationStack {
            ZStack {
                Color.green.opacity(0.1).ignoresSafeArea()
                
                VStack(spacing: 20) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.green)
                    
                    Text("正念暫停")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("在繁忙中找回內心的平靜")
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("正念暫停")
        }
    }
}

#Preview {
    MainTabView()
}
