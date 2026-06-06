//
//  PhotoKitService.swift
//  Glimmer
//
//  Created by Gemini on 2026/5/25.
//

import Foundation
import Photos
import UIKit
import Combine
import SwiftUI
import PhotosUI

/// 輕量化導覽包裹結構體
struct MuseumNavigationItem: Identifiable, Hashable {
    let id = UUID()
    let photoIdentifier: String
    let pickerItem: PhotosPickerItem?
    
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    static func == (lhs: MuseumNavigationItem, rhs: MuseumNavigationItem) -> Bool { lhs.id == rhs.id }
}

/// 負責處理相簿互動與全域路由狀態的單例服務
@MainActor
final class PhotoKitService: ObservableObject {
    static let shared = PhotoKitService()
    
    // MARK: - 幻燈片播放狀態 (解耦維護)
    @Published var cachedSlideshowImages: [UIImage] = []
    @Published var cachedSlideshowAssets: [PHAsset] = [] // 💡 儲存原始資產供選取使用
    @Published var currentSlideIndex: Int = 0
    @Published var smartCollectionTitle: String = ""
    @Published var smartCollectionSubtitle: String = ""
    
    /// 儲存幻燈片對應的原始 ID 與情感文字，用於即時捕捉與展示
    private var cachedAssetIDs: [String] = []
    private var cachedMetadata: [(title: String, subtitle: String)] = []
    
    private var slideshowTimer: Timer?
    private var isTimerPaused: Bool = false
    
    // MARK: - 基礎路由狀態
    @Published var activeNavigationItem: MuseumNavigationItem? = nil
    @Published var photosPickerSelection: PhotosPickerItem? = nil {
        didSet {
            if let selection = photosPickerSelection {
                print("📸 [Service] 偵測到選取器內容已更新")
                handlePickedItem(selection)
            }
        }
    }
    
    private init() {}
    
    // MARK: - 幻燈片大腦核心控制
    
    func startSlideshowTimer() {
        stopSlideshowTimer()
        isTimerPaused = false
        slideshowTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self = self, !self.cachedSlideshowImages.isEmpty, !self.isTimerPaused else { return }
                withAnimation(.easeInOut(duration: 1.0)) {
                    self.currentSlideIndex = (self.currentSlideIndex + 1) % self.cachedSlideshowImages.count
                    self.updateDisplayMetadata()
                }
            }
        }
    }
    
    func stopSlideshowTimer() {
        slideshowTimer?.invalidate()
        slideshowTimer = nil
    }
    
    func pauseSlideshowTimer() {
        isTimerPaused = true
        print("⏸️ [Service] 幻燈片計時器已凍結")
    }
    
    func resumeSlideshowTimer() {
        isTimerPaused = false
        print("▶️ [Service] 幻燈片計時器已恢復")
    }
    
    func getTargetIdentifierAtCurrentIndex() -> String? {
        guard currentSlideIndex < cachedAssetIDs.count else { return nil }
        return cachedAssetIDs[currentSlideIndex]
    }
    
    private func updateDisplayMetadata() {
        guard currentSlideIndex < cachedMetadata.count else { return }
        let metadata = cachedMetadata[currentSlideIndex]
        self.smartCollectionTitle = metadata.title
        self.smartCollectionSubtitle = metadata.subtitle
    }
    
    /// 💡 三層防禦抓取並跨庫比對情感文字
    func fetchAndCacheSmartMemoryCollection(archivedMemories: [MemoryAsset]) async {
        let fetchLimit = 8
        var targetAssets: [PHAsset] = []
        var sourceLabel = "" // 💡 標註抓取來源
        
        // 【第一層防禦】：去年的這個月
        let calendar = Calendar.current
        let now = Date()
        if let lastYear = calendar.date(byAdding: .year, value: -1, to: now),
           let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: lastYear)),
           let endOfMonth = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: startOfMonth) {
            
            let options = PHFetchOptions()
            options.predicate = NSPredicate(format: "creationDate >= %@ AND creationDate <= %@", startOfMonth as NSDate, endOfMonth as NSDate)
            options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
            options.fetchLimit = fetchLimit
            
            let result = PHAsset.fetchAssets(with: .image, options: options)
            result.enumerateObjects { asset, _, _ in targetAssets.append(asset) }
            if !targetAssets.isEmpty { sourceLabel = "HISTORY" }
        }
        
        // 【第二層 Fallback】：最愛相簿
        if targetAssets.isEmpty {
            let favorites = PHAssetCollection.fetchAssetCollections(with: .smartAlbum, subtype: .smartAlbumFavorites, options: nil)
            if let collection = favorites.firstObject {
                let options = PHFetchOptions()
                options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
                options.fetchLimit = fetchLimit
                let result = PHAsset.fetchAssets(in: collection, options: options)
                result.enumerateObjects { asset, _, _ in targetAssets.append(asset) }
                if !targetAssets.isEmpty { sourceLabel = "FAVORITE" }
            }
        }
        
        // 【第三層 保險鎖】：最新加入的照片
        if targetAssets.isEmpty {
            let options = PHFetchOptions()
            options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
            options.fetchLimit = fetchLimit
            let result = PHAsset.fetchAssets(with: .image, options: options)
            result.enumerateObjects { asset, _, _ in targetAssets.append(asset) }
            sourceLabel = "RECENT"
        }
        
        guard !targetAssets.isEmpty else { return }
        
        // 【跨庫交叉比對】：情感文字提煉
        var tempMetadata: [(title: String, subtitle: String)] = []
        var tempIDs: [String] = []
        
        for asset in targetAssets {
            tempIDs.append(asset.localIdentifier)
            if let memory = archivedMemories.first(where: { $0.photoIdentifier == asset.localIdentifier }) {
                // 【命中紀錄】：重溫當年的感人文字
                tempMetadata.append((
                    title: "重溫那天的感動",
                    subtitle: "[當年日記] \(memory.reflectionText)"
                ))
            } else {
                // 【未命中紀錄】：根據來源識別標題
                let displayTitle = (sourceLabel == "HISTORY") ? "歷史上的今天" : "時光拾遺"
                tempMetadata.append((
                    title: displayTitle,
                    subtitle: "這幅畫面曾駐留於你的時光中，現在回看，心境有了什麼轉變？"
                ))
            }
        }
        
        // 【背景快取管線】：預載圖片
        let images = await withTaskGroup(of: UIImage?.self) { group in
            for asset in targetAssets {
                group.addTask { return await self.loadThumbnail(for: asset) }
            }
            var results: [UIImage] = []
            for await image in group { if let img = image { results.append(img) } }
            return results
        }
        
        self.cachedSlideshowImages = images
        self.cachedSlideshowAssets = targetAssets // 💡 保存原始資產
        self.cachedAssetIDs = tempIDs
        self.cachedMetadata = tempMetadata
        self.currentSlideIndex = 0
        self.updateDisplayMetadata()
        self.startSlideshowTimer()
    }
    
    private func loadThumbnail(for asset: PHAsset) async -> UIImage? {
        let manager = PHImageManager.default()
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        options.isSynchronous = false
        
        return await withCheckedContinuation { continuation in
            manager.requestImage(for: asset, targetSize: CGSize(width: 600, height: 400), contentMode: .aspectFill, options: options) { image, info in
                let isDegraded = info?[PHImageResultIsDegradedKey] as? Bool ?? false
                if !isDegraded {
                    continuation.resume(returning: image)
                }
            }
        }
    }
    
    // MARK: - 基礎照片載入與權限
    
    private func handlePickedItem(_ item: PhotosPickerItem) {
        let identifier = item.itemIdentifier ?? "SESSION_TEMP_\(UUID().uuidString)"
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.activeNavigationItem = MuseumNavigationItem(photoIdentifier: identifier, pickerItem: item)
            self.photosPickerSelection = nil
        }
    }
    
    func requestAuthorization() async -> Bool {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if status == .notDetermined {
            let newStatus = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            return newStatus == .authorized || newStatus == .limited
        }
        return status == .authorized || status == .limited
    }
    
    func loadImage(by identifier: String, targetSize: CGSize = CGSize(width: 1000, height: 1000)) async -> UIImage? {
        if identifier.hasPrefix("SESSION_TEMP_") { return nil }
        let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil)
        guard let asset = fetchResult.firstObject else { return nil }
        
        let manager = PHImageManager.default()
        let options = PHImageRequestOptions()
        options.isNetworkAccessAllowed = true
        options.deliveryMode = .highQualityFormat
        options.isSynchronous = false
        
        return await withCheckedContinuation { continuation in
            var isResumed = false
            manager.requestImage(for: asset, targetSize: targetSize, contentMode: .aspectFill, options: options) { image, info in
                let isDegraded = info?[PHImageResultIsDegradedKey] as? Bool ?? false
                if !isDegraded && !isResumed {
                    isResumed = true
                    continuation.resume(returning: image)
                }
            }
        }
    }
    
    /// 獲取相片的原始拍攝日期
    func fetchCreationDate(for identifier: String) -> Date? {
        let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil)
        return fetchResult.firstObject?.creationDate
    }
}
