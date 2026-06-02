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
        
        let typesToRead: Set<HKObjectType> = [heartRateType, hrvType]
        
        do {
            try await healthStore.requestAuthorization(toShare: [], read: typesToRead)
        } catch {
            throw GlimmerCoreError.healthKitUnauthorized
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
