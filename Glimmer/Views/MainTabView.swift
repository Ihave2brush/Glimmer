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
            
            MemoryMuseumView()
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
                Color.green.ignoresSafeArea()
                
                Text("正念暫停主頁")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundColor(.white)
            }
            .navigationTitle("正念暫停")
        }
    }
}

struct MemoryMuseumView: View {
    var body: some View {
        NavigationStack {
            ZStack {
                Color.purple.ignoresSafeArea()
                
                Text("回憶博物館主頁")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundColor(.white)
            }
            .navigationTitle("回憶博物館")
        }
    }
}

#Preview {
    MainTabView()
}
