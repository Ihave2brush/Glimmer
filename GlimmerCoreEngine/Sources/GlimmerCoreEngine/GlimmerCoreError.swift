import Foundation

/// Glimmer 核心引擎自訂錯誤類型
public enum GlimmerCoreError: LocalizedError {
    /// 此裝置不支援 HealthKit 生理數據讀取
    case healthKitNotAvailable
    /// HealthKit 權限遭拒絕
    case healthKitUnauthorized
    /// 最近 10 分鐘內無生理數據波動
    case noBiometricDataInWindow
    /// 無法感應到 Apple Watch
    case watchNotReachable
    
    public var errorDescription: String? {
        switch self {
        case .healthKitNotAvailable:
            return "此裝置不支援 HealthKit 生理數據讀取。"
        case .healthKitUnauthorized:
            return "時光博物館的鑰匙不見了：HealthKit 權限遭拒絕。"
        case .noBiometricDataInWindow:
            return "最近 10 分鐘內無生理數據波動。"
        case .watchNotReachable:
            return "牽手訊號中斷：無法感應到 Apple Watch。"
        }
    }
}
