//
//  HapticManager.swift
//  Glimmer
//
//  Created by Gemini on 2026/5/25.
//

import Foundation
import CoreHaptics
import UIKit
import SwiftUI
import Combine

/// 負責驅動 CoreHaptics 高階觸覺反饋的全域調配器
@MainActor
final class HapticManager: ObservableObject {
    static let shared = HapticManager()
    private var engine: CHHapticEngine?
    
    private init() {
        prepareHaptics()
    }
    
    /// 初始化並啟動觸覺引擎，帶有安全降級檢查
    private func prepareHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            print("⚠️ [HapticManager] 裝置硬體不支援 CoreHaptics (可能是模擬器運行)，已自動降級為標準震動。")
            return
        }
        
        do {
            engine = try CHHapticEngine()
            try engine?.start()
            
            // 處理引擎因系統中斷而停止的情況
            engine?.stoppedHandler = { reason in
                print("⚠️ [HapticManager] 觸覺引擎停止運作，原因: \(reason)")
            }
            
            // 處理引擎重置
            engine?.resetHandler = { [weak self] in
                print("🔄 [HapticManager] 觸覺引擎重置中，嘗試重新啟動...")
                do {
                    try self?.engine?.start()
                } catch {
                    print("❌ [HapticManager] 觸覺引擎重新啟動失敗: \(error.localizedDescription)")
                }
            }
        } catch {
            print("❌ [HapticManager] 觸覺引擎建立或啟動失敗: \(error.localizedDescription)")
        }
    }
    
    /// 觸發「吸氣」物理反饋（微弱漸強，營造氣流感）
    func playInhaleHaptic(duration: TimeInterval) {
        playDynamicHaptic(duration: duration, isRampingUp: true)
    }
    
    /// 觸發「呼氣」物理反饋（微弱漸弱，營造釋放感）
    func playExhaleHaptic(duration: TimeInterval) {
        playDynamicHaptic(duration: duration, isRampingUp: false)
    }
    
    /// 安全終止所有運行中的觸覺反饋
    func stopHaptics() {
        engine?.stop()
        // 為了下一次能順利觸發，停止後立即重新準備啟動
        try? engine?.start()
        print("🛑 [HapticManager] 已安全終止所有觸覺反饋")
    }
    
    /// 觸發「雙重強效脈衝」（模擬心跳感，用於蝴蝶拍拍）
    func playDoublePulseHaptic() {
        guard let engine = engine else {
            // 安全降級：模擬器或不支援的設備
            let generator = UIImpactFeedbackGenerator(style: .heavy)
            generator.prepare()
            generator.impactOccurred()
            return
        }
        
        // 第一下：極致強度與銳利度
        let intensity1 = CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0)
        let sharpness1 = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.8)
        let event1 = CHHapticEvent(eventType: .hapticTransient, parameters: [intensity1, sharpness1], relativeTime: 0)
        
        // 第二下：略微減弱以營造心跳的回聲感
        let intensity2 = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.85)
        let sharpness2 = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.7)
        let event2 = CHHapticEvent(eventType: .hapticTransient, parameters: [intensity2, sharpness2], relativeTime: 0.12)
        
        do {
            let pattern = try CHHapticPattern(events: [event1, event2], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
            print("💓 [HapticManager] 已觸發雙重強效脈衝")
        } catch {
            print("❌ [HapticManager] 雙重脈衝播放失敗: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Private 核心連續參數控制邏輯
    
    private func playDynamicHaptic(duration: TimeInterval, isRampingUp: Bool) {
        guard let engine = engine else {
            // 安全降級：模擬器或不支援的設備使用 UIImpactFeedbackGenerator (調降強度)
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.prepare()
            generator.impactOccurred()
            return
        }
        
        // 💡 調整重點：調降基礎強度與銳利度，讓手感更柔軟
        let intensityParam = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.35)
        let sharpnessParam = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)
        let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [intensityParam, sharpnessParam], relativeTime: 0, duration: duration)
        
        // 💡 調整漸變曲線：峰值限制在 0.45 以內，且避免從 0 開始以維持連續感
        let startValue: Float = isRampingUp ? 0.05 : 0.65
        let endValue: Float = isRampingUp ? 0.65 : 0.05
        
        let intensityCurve = CHHapticParameterCurve(
            parameterID: .hapticIntensityControl,
            controlPoints: [
                CHHapticParameterCurve.ControlPoint(relativeTime: 0, value: startValue),
                CHHapticParameterCurve.ControlPoint(relativeTime: duration * 0.5, value: (startValue + endValue) / 2.0),
                CHHapticParameterCurve.ControlPoint(relativeTime: duration, value: endValue)
            ],
            relativeTime: 0
        )
        
        let sharpnessCurve = CHHapticParameterCurve(
            parameterID: .hapticSharpnessControl,
            controlPoints: [
                CHHapticParameterCurve.ControlPoint(relativeTime: 0, value: startValue * 0.5),
                CHHapticParameterCurve.ControlPoint(relativeTime: duration, value: endValue * 0.5)
            ],
            relativeTime: 0
        )
        
        do {
            let pattern = try CHHapticPattern(events: [event], parameterCurves: [intensityCurve, sharpnessCurve])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
            
            print("🌊 [HapticManager] 已播放優化後的溫和觸覺 (峰值: 0.45)")
        } catch {
            print("❌ [HapticManager] 觸覺播放失敗: \(error.localizedDescription)")
        }
    }
}
