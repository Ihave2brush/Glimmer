//
//  WatchMainView.swift
//  GlimmerWatch Watch App
//
//  Created by Kimi on 2026/6/2.
//

import SwiftUI

struct WatchMainView: View {
    @StateObject private var receiverManager = WatchHapticReceiverManager.shared
    
    var body: some View {
        ZStack {
            // 背景深藍色漸層 (與 iPhone deepOceanBlue 同步感)
            Color.black.ignoresSafeArea()
            
            RadialGradient(
                gradient: Gradient(colors: [Color(red: 0.05, green: 0.15, blue: 0.3).opacity(0.8), Color.black]),
                center: .center,
                startRadius: 5,
                endRadius: 160
            ).ignoresSafeArea()
            
            switch receiverManager.currentMode {
            case .idle:
                IdleView()
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            case .butterflyTap:
                ButterflyTapPulseView()
                    .transition(.opacity.combined(with: .scale(scale: 1.05)))
            }
        }
    }
}

// MARK: - Idle View
struct IdleView: View {
    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            gradient: Gradient(colors: [Color.blue.opacity(0.3), Color.clear]),
                            center: .center,
                            startRadius: 0,
                            endRadius: 60
                        )
                    )
                    .frame(width: 120, height: 120)
                
                Image(systemName: "sparkles")
                    .font(.system(size: 40))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.white, .blue.opacity(0.6)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            
            Text("微光陪伴中...")
                .font(.system(.body, design: .rounded))
                .foregroundColor(.white.opacity(0.8))
        }
    }
}

// MARK: - Butterfly Tap Pulse View (完全同步 iPhone 脈衝風格)
struct ButterflyTapPulseView: View {
    @StateObject private var receiverManager = WatchHapticReceiverManager.shared
    
    @State private var circleScale: CGFloat = 1.0
    @State private var auraOpacity: Double = 0.5
    @State private var circleBlur: CGFloat = 20
    
    private let butterflyBlue = Color(red: 0.4, green: 0.7, blue: 1.0)
    
    var body: some View {
        ZStack {
            // A. 外圍暈染
            Circle()
                .fill(butterflyBlue.opacity(0.2))
                .frame(width: 200)
                .blur(radius: circleBlur)
                .scaleEffect(circleScale * 1.4)
            
            // B. 主圓圈線條
            Circle()
                .stroke(
                    LinearGradient(colors: [.white.opacity(0.6), butterflyBlue.opacity(0.3)], startPoint: .top, endPoint: .bottom),
                    lineWidth: 2
                )
                .frame(width: 140)
                .blur(radius: 2)
                .scaleEffect(circleScale * 1.1)
            
            // C. 核心毛玻璃感圓圈
            Circle()
                .fill(.ultraThinMaterial)
                .frame(width: 100)
                .overlay(Circle().stroke(Color.white.opacity(0.2), lineWidth: 0.5))
                .shadow(color: butterflyBlue.opacity(0.3), radius: 20)
                .scaleEffect(circleScale)
            
            // D. 核心亮點
            Circle()
                .fill(Color.white)
                .frame(width: 10, height: 10)
                .blur(radius: 2)
                .opacity(auraOpacity)
        }
        .onChange(of: receiverManager.tapTrigger) {
            triggerPulse()
        }
    }
    
    private func triggerPulse() {
        // 🚀 完全同步 iPhone 的彈簧動畫參數 (加速版)
        withAnimation(.spring(response: 0.25, dampingFraction: 0.5)) {
            circleScale = 1.2
            auraOpacity = 0.9
            circleBlur = 35
        }
        
        // 快速彈回原位
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation(.spring()) {
                circleScale = 1.0
                auraOpacity = 0.5
                circleBlur = 20
            }
        }
    }
}

#Preview {
    WatchMainView()
}
