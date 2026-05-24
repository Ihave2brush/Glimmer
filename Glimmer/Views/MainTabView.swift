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

struct CompanionView: View {
    @ObservedObject var notificationManager = NotificationManager.shared
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.blue.ignoresSafeArea()
                
                VStack(spacing: 30) {
                    Text("日常陪伴主頁")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(.white)
                    
                    if !notificationManager.isAuthorized {
                        Text("⚠️ 通知權限尚未開啟，請至設定檢查")
                            .foregroundColor(.yellow)
                            .font(.caption)
                    }
                    
                    Button(action: {
                        print("DEBUG: Test button tapped")
                        notificationManager.requestAuthorization()
                        notificationManager.scheduleTestNotification(
                            after: 10,
                            title: "Glimmer 溫暖問候",
                            body: "這是日常陪伴的測試通知，看到代表功能跑通囉！"
                        )
                    }) {
                        Text("測試：排程 10 秒後通知")
                            .font(.headline)
                            .padding()
                            .background(Color.white)
                            .foregroundColor(.blue)
                            .cornerRadius(10)
                            .shadow(radius: 5)
                    }
                }
            }
            .navigationTitle("日常陪伴")
        }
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
