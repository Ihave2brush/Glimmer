import Foundation
#if canImport(UIKit)
import UIKit
#elseif canImport(WatchKit)
import WatchKit
#endif
import SwiftDate
import DynamicColor
#if os(iOS)
import AudioKit
#endif

/// GlimmerCoreEngine 基礎骨架
/// 負責底層演算邏輯、硬體通訊與生理數據分析
public struct GlimmerCore {
    
    public init() {}
    
    /// 引擎測試方法：驗證三方套件編譯連結是否暢通
    public static func testEngine() {
        print("🚀 [GlimmerCoreEngine] 啟動中...")
        
        // 1. 測試 SwiftDate 連結
        let _ = Date().inDefaultRegion()
        print("📅 SwiftDate 驗證成功")
        
        // 2. 測試 DynamicColor 連結
        #if canImport(UIKit)
        let testColor = UIColor.blue
        let _ = testColor.lighter()
        print("🎨 DynamicColor (UIKit) 驗證成功")
        #elseif canImport(WatchKit)
        let testColor = UIColor.blue
        let _ = testColor.lighter()
        print("🎨 DynamicColor (WatchKit) 驗證成功")
        #endif
        
        // 3. 測試 AudioKit 連結
        #if os(iOS)
        print("🔊 AudioKit 符號加載成功 (iOS)")
        #else
        print("⏭️ AudioKit 在此平台跳過")
        #endif
    }
}
