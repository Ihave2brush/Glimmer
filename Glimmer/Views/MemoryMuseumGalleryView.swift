//
//  MemoryMuseumGalleryView.swift
//  Glimmer
//
//  Created by Gemini on 2026/5/25.
//

import SwiftUI
import SwiftData
import Photos
import PhotosUI

/// 回憶博物館主畫面：展示已封存的記憶與提供新的內省機會
struct MemoryMuseumGalleryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MemoryAsset.timestamp, order: .reverse) var archivedMemories: [MemoryAsset]
    
    // 💡 監聽全域大腦單例
    @ObservedObject private var photoService = PhotoKitService.shared
    
    @State private var isAuthorized: Bool = false
    @State private var weeklyFavorites: [PHAsset] = []
    @State private var onThisDayAssets: [PHAsset] = []
    @State private var selectedMemory: MemoryAsset? = nil
    
    // 💡 採用兩欄柔性網格，間距稍大以維持雜誌感
    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    var body: some View {
        NavigationStack {
            ZStack {
                // 💡 採用淡粉紫的夢幻藝廊漸層背景
                LinearGradient(
                    colors: [Color(red: 0.98, green: 0.96, blue: 1.0), Color(red: 1.0, green: 0.94, blue: 0.96)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ).ignoresSafeArea()
                
                // 💡 注入抽象裝飾元素，增加空間深邃感
                GeometryReader { geometry in
                    ZStack {
                        Circle()
                            .fill(Color.purple.opacity(0.1))
                            .frame(width: 300, height: 300)
                            .blur(radius: 60)
                            .offset(x: -100, y: -50)
                        
                        Circle()
                            .fill(Color.pink.opacity(0.08))
                            .frame(width: 250, height: 250)
                            .blur(radius: 50)
                            .offset(x: geometry.size.width - 150, y: 300)
                    }
                }
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 35) {
                            if !isAuthorized {
                                authorizationFallbackView
                            } else {
                                // 1. 今日推薦區塊
                                if !onThisDayAssets.isEmpty || !weeklyFavorites.isEmpty {
                                    recommendationSection
                                } else {
                                    emptyRecommendationView
                                }
                                
                                // 2. 歷史封存：注入電影海報排版美學
                                VStack(alignment: .leading, spacing: 18) {
                                    Text("已封存的時光")
                                        .font(.title2)
                                        .fontWeight(.bold)
                                        .padding(.horizontal, 20)
                                    
                                    if archivedMemories.isEmpty {
                                        emptyGalleryView
                                    } else {
                                        // 💡 採用 LazyVGrid 配合自適應 Cell
                                        LazyVGrid(columns: columns, spacing: 20) {
                                            ForEach(archivedMemories) { memory in
                                                Button {
                                                    selectedMemory = memory
                                                } label: {
                                                    MemoryGridCell(memory: memory)
                                                }
                                                .buttonStyle(.plain)
                                                .contextMenu {
                                                    Button(role: .destructive) {
                                                        deleteMemory(memory)
                                                    } label: {
                                                        Label("刪除這段記憶", systemImage: "trash")
                                                    }
                                                }
                                            }
                                        }
                                        .padding(.horizontal, 20)
                                    }
                                }
                                Spacer(minLength: 50)
                            }
                        }
                        .padding(.vertical, 20)
                    }
                }
            }
            .navigationTitle("回憶博物館")
            .navigationDestination(item: $photoService.activeNavigationItem) { item in
                MuseumReflectionView(
                    photoIdentifier: item.photoIdentifier,
                    pickerItem: item.pickerItem,
                    promptQuestion: getRandomPrompt()
                )
                .onAppear { print("🧭 [View] 路由成功導向：內省頁面已開啟") }
            }
            .navigationDestination(item: $selectedMemory) { memory in
                MemoryDetailView(memory: memory)
            }
            .toolbar {
                if isAuthorized {
                    ToolbarItem(placement: .topBarTrailing) {
                        PhotosPicker(selection: Binding(
                            get: { photoService.photosPickerSelection },
                            set: { val in photoService.photosPickerSelection = val }
                        ), 
                        matching: .images,
                        photoLibrary: .shared()) {
                            Image(systemName: "plus.circle.fill").font(.title3).foregroundColor(.accentColor)
                        }
                    }
                }
            }
            .task {
                isAuthorized = await photoService.requestAuthorization()
                if isAuthorized {
                    weeklyFavorites = await photoService.fetchWeeklyFavorites(limit: 5)
                    onThisDayAssets = await photoService.fetchOnThisDayAssets()
                }
            }
        }
    }
    
    // MARK: - Helper Functions
    
    private func deleteMemory(_ memory: MemoryAsset) {
        let feedback = UIImpactFeedbackGenerator(style: .medium); feedback.impactOccurred()
        modelContext.delete(memory)
        try? modelContext.save()
    }
    
    private func getRandomPrompt() -> String {
        let prompts = [
            "這張照片記錄了哪一個讓你感到內心平靜的瞬間？",
            "如果能回到按下快門的那一刻，你想對當時的自己說什麼？",
            "這張照片中，哪一個細節最能代表你當時的快樂？",
            "看著這張照片，你當下最想感謝誰？"
        ]
        return prompts.randomElement() ?? prompts[0]
    }
    
    // MARK: - Subviews
    
    private var emptyRecommendationView: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("時光拾遺")
                .font(.title2)
                .fontWeight(.bold)
                .padding(.horizontal, 20)
            
            VStack(spacing: 15) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [.purple.opacity(0.1), .pink.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 80, height: 80)
                    Image(systemName: "sparkles.rectangle.stack")
                        .font(.system(size: 32))
                        .foregroundColor(.purple.opacity(0.5))
                }
                
                VStack(spacing: 6) {
                    Text("正在為您尋找觸動瞬間...")
                        .font(.headline)
                        .foregroundColor(.primary.opacity(0.8))
                    Text("系統會自動從您的相簿中挑選精選照片")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(.white.opacity(0.4))
                    .background(.ultraThinMaterial)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .stroke(Color.purple.opacity(0.1), lineWidth: 1)
            )
            .padding(.horizontal, 20)
            .shadow(color: .black.opacity(0.03), radius: 10, y: 5)
        }
    }
    
    private var recommendationSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("時光拾遺")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text("那些可能被遺忘的閃光瞬間")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "sparkles")
                    .foregroundColor(.purple.opacity(0.6))
                    .font(.title3)
            }
            .padding(.horizontal, 20)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 20) {
                    let items = onThisDayAssets + weeklyFavorites
                    ForEach(items, id: \.localIdentifier) { asset in
                        RecommendationCard(asset: asset) {
                            PhotoKitService.shared.activeNavigationItem = MuseumNavigationItem(photoIdentifier: asset.localIdentifier, pickerItem: nil)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 10)
            }
        }
    }
    
    private var emptyGalleryView: some View {
        VStack(spacing: 15) {
            Image(systemName: "photo.on.rectangle.angled").font(.largeTitle).foregroundColor(.secondary.opacity(0.3))
            Text("尚未有封存的記憶").foregroundColor(.secondary)
        }.frame(maxWidth: .infinity).padding(.top, 50)
    }
    
    private var authorizationFallbackView: some View {
        VStack(spacing: 20) {
            Text("需要相簿權限才能喚醒回憶").font(.headline)
            Button("開啟權限") { if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) } }.buttonStyle(.borderedProminent)
        }.frame(maxWidth: .infinity).padding(.top, 100)
    }
}

// MARK: - Support Views

/// 🎬 重構：電影海報排版風格 MemoryGridCell
struct MemoryGridCell: View {
    let memory: MemoryAsset
    @State private var image: UIImage? = nil
    
    var body: some View {
        // 💡 使用照片作為滿版背景，移除所有硬編碼高度
        ZStack(alignment: .bottom) {
            // 1. 照片背景層
            Group {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    Rectangle()
                        .fill(Color.gray.opacity(0.1))
                        .overlay(ProgressView())
                }
            }
            .frame(minWidth: 0, maxWidth: .infinity)
            .frame(minHeight: 200, maxHeight: 300) // 自然伸縮範圍
            .clipped()
            
            // 2. 底部文字抽屜：注入毛玻璃防護牆
            VStack(alignment: .leading, spacing: 4) {
                Text(memory.reflectionText)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.primary)
                    .lineLimit(2) // 🚫 嚴格防溢出限制
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                HStack {
                    Text(memory.timestamp.formatted(date: .abbreviated, time: .omitted))
                    Spacer()
                    Text(memory.petFormAtTime)
                }
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.secondary)
            }
            .padding(10)
            .background(.ultraThinMaterial) // 💎 高級毛玻璃質感
        }
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
        .task {
            // 請求適合網格顯示的尺寸
            image = await PhotoKitService.shared.loadImage(by: memory.photoIdentifier, targetSize: CGSize(width: 500, height: 600))
        }
    }
}

struct RecommendationCard: View {
    let asset: PHAsset
    let action: () -> Void
    @State private var image: UIImage? = nil
    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottomLeading) {
                if let image {
                    Image(uiImage: image).resizable().aspectRatio(contentMode: .fill).frame(width: 250, height: 160).clipped()
                } else {
                    Rectangle().fill(Color.gray.opacity(0.2)).frame(width: 250, height: 160)
                    ProgressView()
                }
                LinearGradient(colors: [.black.opacity(0.6), .clear], startPoint: .bottom, endPoint: .top)
                Text("回顧這段時光...").font(.caption).fontWeight(.bold).foregroundColor(.white).padding()
            }.cornerRadius(20)
        }.task { image = await PhotoKitService.shared.loadImage(by: asset.localIdentifier, targetSize: CGSize(width: 500, height: 320)) }
    }
}
