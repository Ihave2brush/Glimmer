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
        let session = WCSession.default
        
        // 1. 基礎檢查：Session 必須激活
        guard session.activationState == .activated else {
            self.isWatchReachable = false
            return 
        }
        
        // 2. 準備訊息
        let message: [String: Any] = [
            "action": "butterflyTap",
            "cycle": cycle,
            "timestamp": Date().timeIntervalSince1970
        ]
        
        // 3. 安全發送：只有在可達時才使用即時訊息，否則使用背景傳輸
        if session.isReachable {
            self.isWatchReachable = true
            session.sendMessage(message, replyHandler: nil) { error in
                print("⚠️ [WatchConnect] 即時訊息發送失敗 (可能轉背景): \(error.localizedDescription)")
                // 即時訊息失敗時，自動降級為背景傳輸，確保手錶遲早會收到
                session.transferUserInfo(message)
            }
        } else {
            self.isWatchReachable = false
            // 🚀 關鍵修復：手錶 App 未開啟時，改用 transferUserInfo
            // 這不會導致 iPhone 閃退，且系統會保證在手錶 App 啟動時送達
            session.transferUserInfo(message)
        }
        
        // 4. iPhone 本地端觸覺補償
        #if os(iOS)
        // 🚀 邏輯修正：只有在 cycle 為 0.0 (代表左側) 時，iPhone 才震動
        if cycle == 0.0 {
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
