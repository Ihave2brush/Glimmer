import Foundation
import HealthKit

/// 負責生理數據讀取與分析的單例管理員
@MainActor
public final class GlimmerHealthManager {
    public static let shared = GlimmerHealthManager()
    
    private let healthStore = HKHealthStore()
    
    // 定義需要的數據類型
    private let heartRateType = HKQuantityType.quantityType(forIdentifier: .heartRate)!
    private let hrvType = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN)!
    
    private init() {}
    
    /// 請求 HealthKit 授權
    public func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw GlimmerCoreError.healthKitNotAvailable
        }
        
        // 使用原始字串確保相容性
        let stateOfMindType = HKObjectType.categoryType(forIdentifier: HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierStateOfMind"))!
        
        let typesToRead: Set<HKObjectType> = [heartRateType, hrvType]
        let typesToShare: Set<HKSampleType> = [stateOfMindType]
        
        do {
            try await healthStore.requestAuthorization(toShare: typesToShare, read: typesToRead)
        } catch {
            throw GlimmerCoreError.healthKitUnauthorized
        }
    }
    
    /// 將心理健康狀態（心情與平靜度）回寫至 Apple 健康
    /// - Parameters:
    ///   - valence: 平靜分數，範圍 -1.0 (極度不適) 到 1.0 (極度愉悅)
    ///   - note: 伴隨心情的文字描述或練習標籤
    public func writeMentalHealthState(valence: Double, note: String) async throws {
        // 建立心理狀態紀錄 (iOS 18+ 原生支援)
        if #available(iOS 18.0, *) {
            let stateOfMind = HKStateOfMind(
                date: Date(),
                kind: .momentaryEmotion,
                valence: valence,
                labels: [],
                associations: [],
                metadata: ["HKDescription": "Glimmer: \(note)"]
            )
            
            do {
                try await healthStore.save(stateOfMind)
                print("✅ [HealthManager] 成功回寫心理狀態：Valence \(valence)")
            } catch {
                print("❌ [HealthManager] 回寫失敗：\(error.localizedDescription)")
                throw error
            }
        } else {
            print("⚠️ [HealthManager] 當前系統版本不支援 HKStateOfMind")
        }
    }

    /// 獲取最新的心率與 HRV 數據（10分鐘窗口）
    public func fetchLatestBiometricData() async throws -> (heartRate: Double, hrv: Double) {
        let now = Date()
        let tenMinutesAgo = now.addingTimeInterval(-600)
        let predicate = HKQuery.predicateForSamples(withStart: tenMinutesAgo, end: now, options: .strictStartDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
        
        // 使用 TaskGroup 並行獲取兩項數據
        return try await withThrowingTaskGroup(of: (String, Double?).self) { group in
            // 查詢心率
            group.addTask {
                let val = try await self.queryLatestSample(for: self.heartRateType, predicate: predicate, sortDescriptor: sortDescriptor)
                return ("HR", val?.quantity.doubleValue(for: HKUnit(from: "count/min")))
            }
            
            // 查詢 HRV
            group.addTask {
                let val = try await self.queryLatestSample(for: self.hrvType, predicate: predicate, sortDescriptor: sortDescriptor)
                return ("HRV", val?.quantity.doubleValue(for: .secondUnit(with: .milli)))
            }
            
            var results: [String: Double] = [:]
            for try await (type, value) in group {
                if let value = value {
                    results[type] = value
                }
            }
            
            guard let hr = results["HR"], let hrv = results["HRV"] else {
                throw GlimmerCoreError.noBiometricDataInWindow
            }
            
            return (hr, hrv)
        }
    }
    
    /// 通用查詢方法：獲取最新一筆樣本
    private func queryLatestSample(for type: HKQuantityType, predicate: NSPredicate, sortDescriptor: NSSortDescriptor) async throws -> HKQuantitySample? {
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: 1, sortDescriptors: [sortDescriptor]) { _, samples, error in
                if let error = error {
                    // 若為權限問題，HealthKit 可能返回 error
                    continuation.resume(throwing: error)
                    return
                }
                continuation.resume(returning: samples?.first as? HKQuantitySample)
            }
            healthStore.execute(query)
        }
    }
}
