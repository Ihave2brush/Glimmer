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
    
    private func handlePickedItem(_ item: PhotosPickerItem) {
        // ✨ 彈性識別碼策略：優先使用系統 ID，若無則產生臨時 ID 確保流程不中斷
        let identifier = item.itemIdentifier ?? "SESSION_TEMP_\(UUID().uuidString)"
        
        if item.itemIdentifier == nil {
            print("⚠️ [Service] 無法取得系統持久 ID (可能受限或非相簿圖片)，將使用臨時 ID 跳轉")
        } else {
            print("📸 [Service] 1. 成功取得識別碼: \(identifier)，準備進入防撞延遲...")
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.activeNavigationItem = MuseumNavigationItem(
                photoIdentifier: identifier,
                pickerItem: item
            )
            print("🎯 [Service] 2. 全域路由信號已點亮 -> 強制跳轉")
            self.photosPickerSelection = nil
        }
    }
    
    func requestAuthorization() async -> Bool {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        print("📸 [PhotoKitService] 當前相簿權限狀態: \(status.rawValue)")
        if status == .notDetermined {
            let newStatus = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            return newStatus == .authorized || newStatus == .limited
        }
        return status == .authorized || status == .limited
    }
    
    func fetchWeeklyFavorites(limit: Int = 10) async -> [PHAsset] {
        let options = PHFetchOptions()
        options.predicate = NSPredicate(format: "favorite == YES")
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.fetchLimit = limit
        let result = PHAsset.fetchAssets(with: .image, options: options)
        var assets: [PHAsset] = []
        result.enumerateObjects { asset, _, _ in assets.append(asset) }
        return assets
    }
    
    func fetchOnThisDayAssets() async -> [PHAsset] {
        let calendar = Calendar.current
        let today = Date()
        let month = calendar.component(.month, from: today)
        let day = calendar.component(.day, from: today)
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        let allPhotos = PHAsset.fetchAssets(with: .image, options: options)
        var matchedAssets: [PHAsset] = []
        allPhotos.enumerateObjects { asset, _, stop in
            if let date = asset.creationDate {
                if calendar.component(.month, from: date) == month && calendar.component(.day, from: date) == day && !calendar.isDate(date, inSameDayAs: today) {
                    matchedAssets.append(asset)
                }
            }
            if matchedAssets.count >= 5 { stop.pointee = true }
        }
        return matchedAssets
    }
    
    func loadImage(by identifier: String, targetSize: CGSize = CGSize(width: 1000, height: 1000)) async -> UIImage? {
        // 如果是臨時 ID，直接跳過第一防線以節省時間
        if identifier.hasPrefix("SESSION_TEMP_") {
            print("ℹ️ [Service] 偵測為臨時 ID，跳過 PhotoKit 第一防線")
            return nil
        }
        
        print("🚀 [Service] 開始加載圖片 ID: \(identifier)")
        let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil)
        guard let asset = fetchResult.firstObject else { 
            print("❌ [Service] 找不到持久 Asset")
            return nil 
        }
        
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
                    print("✅ [Service] 持久圖片加載完成")
                    continuation.resume(returning: image)
                } else if info?[PHImageErrorKey] != nil && !isResumed {
                    isResumed = true
                    print("❌ [Service] 持久圖片加載出錯")
                    continuation.resume(returning: nil)
                }
            }
        }
    }
}
