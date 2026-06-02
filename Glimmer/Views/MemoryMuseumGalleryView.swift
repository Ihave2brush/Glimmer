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
    @Query private var petStates: [PetState]
    
    // 💡 監聽全域大腦單例
    @ObservedObject private var photoService = PhotoKitService.shared
    
    @State private var isAuthorized: Bool = false
    @State private var selectedMemory: MemoryAsset? = nil
    
    // 💡 採用兩欄柔性網格
    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    var body: some View {
        NavigationStack {
            ZStack {
                // 💡 背景美學漸層
                LinearGradient(
                    colors: [Color(red: 0.98, green: 0.96, blue: 1.0), Color(red: 1.0, green: 0.94, blue: 0.96)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ).ignoresSafeArea()
                
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 35) {
                            if !isAuthorized {
                                authorizationFallbackView
                            } else {
                                // 1. 智慧時光幻燈片卡片 (修正後的動態推薦區塊)
                                MemorySlideshowCard(archivedMemories: archivedMemories)
                                
                                // 2. 歷史封存
                                VStack(alignment: .leading, spacing: 18) {
                                    Text("已封存的時光")
                                        .font(.title2)
                                        .fontWeight(.bold)
                                        .padding(.horizontal, 20)
                                    
                                    if archivedMemories.isEmpty {
                                        emptyGalleryView
                                    } else {
                                        LazyVGrid(columns: columns, spacing: 20) {
                                            ForEach(archivedMemories) { memory in
                                                Button {
                                                    selectedMemory = memory
                                                } label: {
                                                    MemoryGridCell(memory: memory)
                                                }
                                                .buttonStyle(.plain)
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
                    promptQuestion: "這段回憶為你帶來了什麼？"
                )
            }
            .navigationDestination(item: $selectedMemory) { memory in
                MemoryDetailView(memory: memory)
            }
            .toolbar {
                if isAuthorized {
                    ToolbarItem(placement: .topBarTrailing) {
                        PhotosPicker(selection: $photoService.photosPickerSelection, matching: .images, photoLibrary: .shared()) {
                            Image(systemName: "plus.circle.fill").font(.title3).foregroundColor(.accentColor)
                        }
                    }
                }
            }
            .task {
                isAuthorized = await photoService.requestAuthorization()
            }
            .defensivePhotoPermissionAlert(petState: petStates.first)
        }
    }
    
    // MARK: - Subviews
    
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

// MARK: - Defensive Extensions
extension View {
    func defensivePhotoPermissionAlert(petState: PetState?) -> some View {
        self.alert("時光博物館的鑰匙不見了", isPresented: Binding(
            get: { petState?.showPhotoPermissionAlert ?? false },
            set: { petState?.showPhotoPermissionAlert = $0 }
        )) {
            Button("開啟設定") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
                petState?.showPhotoPermissionAlert = false
            }
            Button("知道了", role: .cancel) {
                petState?.showPhotoPermissionAlert = false
            }
        } message: {
            Text("小精靈需要相簿權限，才能幫你撈取珍貴的回憶卡片進行內省對話。請前往系統設定開啟權限。")
        }
    }
}

// MARK: - 🎬 智慧時光幻燈片卡片 (核心重構：支持點擊進入選取清單)

struct MemorySlideshowCard: View {
    @ObservedObject var photoService = PhotoKitService.shared
    let archivedMemories: [MemoryAsset]
    
    @State private var isShowingSelectionList = false
    
    var body: some View {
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
                Image(systemName: "sparkles").foregroundColor(.purple.opacity(0.6)).font(.title3)
            }
            .padding(.horizontal, 20)
            
            ZStack(alignment: .bottomLeading) {
                // 1. 照片流轉層
                if !photoService.cachedSlideshowImages.isEmpty {
                    let currentImage = photoService.cachedSlideshowImages[photoService.currentSlideIndex]
                    
                    Image(uiImage: currentImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(height: 220)
                        .frame(maxWidth: .infinity)
                        .id(photoService.currentSlideIndex)
                        .transition(.opacity.animation(.easeInOut(duration: 1.0)))
                        .clipped()
                } else {
                    Rectangle()
                        .fill(Color.gray.opacity(0.1))
                        .frame(height: 220)
                        .overlay(ProgressView())
                }
                
                // 2. 沉浸式遮罩與文字
                LinearGradient(colors: [.black.opacity(0.8), .clear], startPoint: .bottom, endPoint: .center)
                    .allowsHitTesting(false)
                
                VStack(alignment: .leading, spacing: 6) {
                    Text(photoService.smartCollectionTitle)
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    Text(photoService.smartCollectionSubtitle)
                        .font(.system(size: 11, weight: .light, design: .rounded))
                        .foregroundColor(.white.opacity(0.9))
                        .lineLimit(2)
                    
                    Text("點擊進入選取照片")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.accentColor.opacity(0.8))
                        .padding(.top, 4)
                }
                .padding(20)
                .allowsHitTesting(false)
            }
            .frame(height: 220)
            .cornerRadius(24)
            .contentShape(Rectangle())
            .shadow(color: .black.opacity(0.1), radius: 15, y: 10)
            .padding(.horizontal, 20)
            .onTapGesture {
                handleSlideshowTap()
            }
        }
        .sheet(isPresented: $isShowingSelectionList, onDismiss: {
            photoService.resumeSlideshowTimer()
        }) {
            SmartCollectionDetailView(
                assets: photoService.cachedSlideshowAssets,
                title: photoService.smartCollectionTitle
            )
        }
        .onAppear {
            if photoService.cachedSlideshowImages.isEmpty {
                Task {
                    await photoService.fetchAndCacheSmartMemoryCollection(archivedMemories: archivedMemories)
                }
            } else {
                photoService.resumeSlideshowTimer()
            }
        }
        .onDisappear {
            photoService.pauseSlideshowTimer()
        }
    }
    
    private func handleSlideshowTap() {
        guard !photoService.cachedSlideshowImages.isEmpty else { return }
        
        // 💡 點擊後暫停輪播，並開啟選取清單
        photoService.pauseSlideshowTimer()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        isShowingSelectionList = true
    }
}

// MARK: - Support Views

struct MemoryGridCell: View {
    let memory: MemoryAsset
    @State private var image: UIImage? = nil
    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                if let image {
                    Image(uiImage: image).resizable().aspectRatio(contentMode: .fill)
                } else {
                    Rectangle().fill(Color.gray.opacity(0.1)).overlay(ProgressView())
                }
            }
            .frame(minWidth: 0, maxWidth: .infinity)
            .frame(height: 200)
            .clipped()
            
            VStack(alignment: .leading, spacing: 4) {
                Text(memory.reflectionText).font(.system(size: 13, weight: .medium)).foregroundColor(.primary).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
                HStack {
                    Text(memory.timestamp.formatted(date: .abbreviated, time: .omitted))
                    Spacer()
                    Text(memory.petFormAtTime)
                }
                .font(.system(size: 9, weight: .bold)).foregroundColor(.secondary)
            }
            .padding(10)
            .background(.ultraThinMaterial)
        }
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
        .task { image = await PhotoKitService.shared.loadImage(by: memory.photoIdentifier, targetSize: CGSize(width: 500, height: 600)) }
    }
}
