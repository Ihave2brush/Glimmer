//
//  SmartCollectionDetailView.swift
//  Glimmer
//
//  Created by Gemini on 2026/5/26.
//

import SwiftUI
import Photos

/// 智慧回憶選取視圖：展示一組照片供使用者挑選
struct SmartCollectionDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var photoService = PhotoKitService.shared
    
    let assets: [PHAsset]
    let title: String
    
    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]
    
    var body: some View {
        NavigationStack {
            ZStack {
                // 背景漸層
                LinearGradient(colors: [Color.white, Color.purple.opacity(0.05)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text("請選取一張照片開始內省之旅")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .padding(.horizontal)
                        
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(assets, id: \.localIdentifier) { asset in
                                AssetThumbnailCell(asset: asset) {
                                    selectAsset(asset)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.vertical)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func selectAsset(_ asset: PHAsset) {
        // 1. 設定全域導覽目標
        photoService.activeNavigationItem = MuseumNavigationItem(
            photoIdentifier: asset.localIdentifier,
            pickerItem: nil
        )
        // 2. 關閉當前選取頁面
        dismiss()
    }
}

struct AssetThumbnailCell: View {
    let asset: PHAsset
    let action: () -> Void
    @State private var image: UIImage? = nil
    
    var body: some View {
        Button(action: action) {
            ZStack {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(minWidth: 0, maxWidth: .infinity)
                        .frame(height: 110)
                        .clipped()
                } else {
                    Rectangle()
                        .fill(Color.gray.opacity(0.1))
                        .frame(height: 110)
                        .overlay(ProgressView())
                }
            }
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.05), radius: 5)
        }
        .task {
            image = await PhotoKitService.shared.loadImage(by: asset.localIdentifier, targetSize: CGSize(width: 300, height: 300))
        }
    }
}
