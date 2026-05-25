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
    
    /// 觸發「吸氣」物理反饋（由弱至強漸變）
    /// - Parameter duration: 吸氣的持續秒數
    func playInhaleHaptic(duration: TimeInterval) {
        playDynamicHaptic(duration: duration, isRampingUp: true)
    }
    
    /// 觸發「呼氣」物理反饋（由強至弱漸變）
    /// - Parameter duration: 呼氣的持續秒數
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
    
    // MARK: - Private 核心連續參數控制邏輯
    
    private func playDynamicHaptic(duration: TimeInterval, isRampingUp: Bool) {
        guard let engine = engine else {
            // 安全降級：模擬器或不支援的設備使用 UIImpactFeedbackGenerator
            let generator = UIImpactFeedbackGenerator(style: isRampingUp ? .medium : .soft)
            generator.prepare()
            generator.impactOccurred()
            print("ℹ️ [HapticManager] 已觸發模擬器降級震動 (RampingUp: \(isRampingUp))")
            return
        }
        
        // 建立連續型事件 (Continuous Event)，時長對齊 SwiftUI 動畫
        let intensityParam = CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0)
        let sharpnessParam = CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
        let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [intensityParam, sharpnessParam], relativeTime: 0, duration: duration)
        
        // 設定動態變化曲線 (Parameter Curves)
        // 吸氣：強度/銳利度從 0.0 -> 1.0
        // 呼氣：強度/銳利度從 1.0 -> 0.0
        let startValue: Float = isRampingUp ? 0.01 : 1.0
        let endValue: Float = isRampingUp ? 1.0 : 0.01
        
        let intensityCurve = CHHapticParameterCurve(
            parameterID: .hapticIntensityControl,
            controlPoints: [
                CHHapticParameterCurve.ControlPoint(relativeTime: 0, value: startValue),
                CHHapticParameterCurve.ControlPoint(relativeTime: duration, value: endValue)
            ],
            relativeTime: 0
        )
        
        let sharpnessCurve = CHHapticParameterCurve(
            parameterID: .hapticSharpnessControl,
            controlPoints: [
                CHHapticParameterCurve.ControlPoint(relativeTime: 0, value: startValue),
                CHHapticParameterCurve.ControlPoint(relativeTime: duration, value: endValue)
            ],
            relativeTime: 0
        )
        
        do {
            // 將事件與曲線包裝成 Pattern 並派發給 Player
            let pattern = try CHHapticPattern(events: [event], parameterCurves: [intensityCurve, sharpnessCurve])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
            
            let phaseStr = isRampingUp ? "吸氣 (0->1)" : "呼氣 (1->0)"
            print("🌊 [HapticManager] 成功播放連續漸變觸覺: \(phaseStr)，時長: \(duration)s")
        } catch {
            print("❌ [HapticManager] 連續漸變觸覺播放失敗: \(error.localizedDescription)")
        }
    }
}
