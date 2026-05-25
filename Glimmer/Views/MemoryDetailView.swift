//
//  MemoryDetailView.swift
//  Glimmer
//
//  Created by Gemini on 2026/5/25.
//

import SwiftUI
import SwiftData
import Photos

/// 回憶詳情視圖：重構為與內省頁面一致的純色藝廊獨立空間
struct MemoryDetailView: View {
    @Environment(\.dismiss) private var dismiss
    let memory: MemoryAsset
    
    @State private var uiImage: UIImage? = nil
    
    var body: some View {
        ZStack {
            // 1. 採用與博物館一致的淡粉紫漸層背景
            LinearGradient(
                colors: [Color(red: 0.98, green: 0.96, blue: 1.0), Color(red: 1.0, green: 0.94, blue: 0.96)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ).ignoresSafeArea()
            
            // 💡 裝飾性柔光球，增加層次
            GeometryReader { geometry in
                Circle()
                    .fill(Color.purple.opacity(0.08))
                    .frame(width: 300, height: 300)
                    .blur(radius: 60)
                    .offset(x: geometry.size.width - 200, y: -100)
            }
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // 2. 內容捲軸
                ScrollView {
                    VStack(spacing: 24) {
                        // 照片展示區（藝廊卡片風格）
                        ZStack {
                            if let image = uiImage {
                                Image(uiImage: image)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .cornerRadius(12)
                                    .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
                            } else {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color(uiColor: .secondarySystemGroupedBackground))
                                    .frame(height: 250)
                                    .overlay(ProgressView())
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 20)

                        // 內容卡片
                        VStack(alignment: .leading, spacing: 20) {
                            // 時間與寵物狀態標籤
                            HStack {
                                Label(memory.timestamp.formatted(date: .long, time: .omitted), systemImage: "calendar")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(memory.petFormAtTime)
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.accentColor.opacity(0.1))
                                    .foregroundColor(.accentColor)
                                    .cornerRadius(8)
                            }
                            
                            Divider()
                            
                            // 當時的引導問題
                            VStack(alignment: .leading, spacing: 8) {
                                Text("當時的啟發")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.secondary)
                                    .textCase(.uppercase)
                                
                                Text(memory.promptQuestion)
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                    .lineSpacing(4)
                            }
                            
                            // 寫下的內省文字
                            VStack(alignment: .leading, spacing: 10) {
                                Text("內省筆記")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.secondary)
                                    .textCase(.uppercase)
                                
                                Text(memory.reflectionText)
                                    .font(.body)
                                    .foregroundColor(.primary)
                                    .lineSpacing(6)
                            }
                        }
                        .padding(25)
                        .background(
                            RoundedRectangle(cornerRadius: 24)
                                .fill(.white.opacity(0.7))
                                .background(.ultraThinMaterial)
                        )
                        .cornerRadius(24)
                        .padding(.horizontal)
                        .shadow(color: .black.opacity(0.08), radius: 15, y: 10)
                        
                        Spacer(minLength: 50)
                    }
                }
            }
        }
        .navigationTitle("時光回顧")
        .navigationBarTitleDisplayMode(.inline)
        // 🎯 關鍵：隱藏 TabBar，讓詳情頁也具備完全的獨立感
        .toolbar(.hidden, for: .tabBar)
        .task {
            uiImage = await PhotoKitService.shared.loadImage(by: memory.photoIdentifier, targetSize: CGSize(width: 1000, height: 1000))
        }
    }
}
