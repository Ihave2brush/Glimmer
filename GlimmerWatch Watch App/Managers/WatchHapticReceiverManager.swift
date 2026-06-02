//
//  WatchHapticReceiverManager.swift
//  GlimmerWatch Watch App
//
//  Created by Kimi on 2026/6/2.
//

import Foundation
import WatchConnectivity
import WatchKit
import SwiftUI
import Combine
import HealthKit

public enum WatchAppMode {
    case idle
    case butterflyTap
}

@MainActor
public final class WatchHapticReceiverManager: NSObject, ObservableObject {
    public static let shared = WatchHapticReceiverManager()
    
    @Published public var currentMode: WatchAppMode = .idle
    @Published public var tapTrigger: Bool = false // 🚀 用於觸發 UI 脈衝動畫
    
    // Background Haptics support
    private var healthStore = HKHealthStore()
    private var workoutSession: HKWorkoutSession?
    
    private override init() {
        super.init()
        print("🚀 [WatchHaptic] 初始化 Manager...")
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
            print("📡 [WatchHaptic] WCSession 啟動中...")
        }
    }
    
    private func startWorkoutSession() {
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .mindAndBody
        configuration.locationType = .indoor
        
        do {
            workoutSession = try HKWorkoutSession(healthStore: healthStore, configuration: configuration)
            workoutSession?.startActivity(with: Date())
            print("💪 [WatchHaptic] 背景 Workout Session 啟動，保持觸覺回饋活躍")
        } catch {
            print("❌ [WatchHaptic] Workout Session 啟動失敗: \(error.localizedDescription)")
        }
    }
    
    private func stopWorkoutSession() {
        workoutSession?.end()
        workoutSession = nil
        print("🛑 [WatchHaptic] 背景 Workout Session 停止")
    }
}

extension WatchHapticReceiverManager: WCSessionDelegate {
    public func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        print("✅ [WatchHaptic] Session 激活完成: \(activationState.rawValue)")
        if let error = error {
            print("❌ [WatchHaptic] 激活失敗: \(error.localizedDescription)")
        }
    }
    
    // 🚀 支援從背景接收複雜功能更新（輔助喚醒 UI）
    public func session(_ session: WCSession, didReceiveUserInfo userInfo: [String : Any] = [:]) {
        self.handleIncomingMessage(userInfo)
    }
    
    public func session(_ session: WCSession, didReceiveMessage message: [String : Any]) {
        self.handleIncomingMessage(message)
    }
    
    private func handleIncomingMessage(_ message: [String : Any]) {
        print("📩 [WatchHaptic] 處理訊息: \(message)")
        
        // Handle Status changes
        if let status = message["status"] as? String {
            Task { @MainActor in
                switch status {
                case "enterButterflyMode":
                    withAnimation(.easeInOut) {
                        self.currentMode = .butterflyTap
                    }
                    self.startWorkoutSession() // 進入模式時啟動 Workout Session 以維持背景震動
                case "exitMode":
                    withAnimation(.easeInOut) {
                        self.currentMode = .idle
                    }
                    self.stopWorkoutSession() // 結束時停止
                default:
                    break
                }
            }
        }
        
        // Handle Butterfly Tap action
        if let action = message["action"] as? String, action == "butterflyTap" {
            // 🚀 邏輯修正：只有在 cycle 為 0.5 (代表右側) 時，手錶才震動與跳動
            if let cycle = message["cycle"] as? Double, cycle == 0.5 {
                Task { @MainActor in
                    // 冗餘防禦：自動強制切換模式
                    if self.currentMode == .idle {
                        withAnimation(.easeInOut) {
                            self.currentMode = .butterflyTap
                        }
                        self.startWorkoutSession()
                    }
                    
                    if self.currentMode == .butterflyTap {
                        WKInterfaceDevice.current().play(.directionUp)
                        self.tapTrigger.toggle()
                    }
                }
            }
        }
    }
}
