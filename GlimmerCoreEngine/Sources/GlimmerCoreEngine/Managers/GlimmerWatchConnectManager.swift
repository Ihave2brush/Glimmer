import Foundation
import WatchConnectivity
#if os(iOS)
import UIKit
#endif

/// 負責 iPhone 與 Apple Watch 溝通與觸覺回饋的單例管理員
@MainActor
public final class GlimmerWatchConnectManager: NSObject, ObservableObject {
    public static let shared = GlimmerWatchConnectManager()
    
    /// 監控 Apple Watch 是否處於可連線狀態
    @Published public var isWatchReachable: Bool = false
    
    #if os(iOS)
    private let impactGenerator = UIImpactFeedbackGenerator(style: .medium)
    #endif
    
    private override init() {
        super.init()
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
    }
    
    /// 觸發蝴蝶拍拍 (Bilateral Haptic Stimulation)
    /// - Parameter cycle: 目前呼吸/拍動的進度 (0.0 ~ 1.0)
    public func triggerBilateralHapticStimulation(cycle: Double) throws {
        // 1. 檢查連線防禦
        guard WCSession.default.isReachable else {
            self.isWatchReachable = false
            throw GlimmerCoreError.watchNotReachable
        }
        self.isWatchReachable = true
        
        // 2. 發送指令給 watchOS
        let message: [String: Any] = [
            "action": "butterflyTap",
            "cycle": cycle,
            "timestamp": Date().timeIntervalSince1970
        ]
        
        WCSession.default.sendMessage(message, replyHandler: nil) { error in
            print("⚠️ [WatchConnect] 訊息發送失敗: \(error.localizedDescription)")
        }
        
        // 3. iPhone 本地端觸覺補償 (模擬左右拍打)
        // 當 cycle 為 0.0 (左拍) 或 0.5 (右拍) 時觸發
        #if os(iOS)
        if cycle == 0.0 || cycle == 0.5 {
            impactGenerator.prepare()
            impactGenerator.impactOccurred()
        }
        #endif
    }
}

// MARK: - WCSessionDelegate
extension GlimmerWatchConnectManager: WCSessionDelegate {
    public func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in
            self.isWatchReachable = session.isReachable
        }
    }
    
    #if os(iOS)
    public func sessionDidBecomeInactive(_ session: WCSession) {
        // iPhone 端專用方法
    }
    
    public func sessionDidDeactivate(_ session: WCSession) {
        // iPhone 端專用方法，結束後重新啟動以支援 Target 切換
        WCSession.default.activate()
    }
    #endif
    
    public func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            self.isWatchReachable = session.isReachable
        }
    }
}
