//
//  MindfulPauseView.swift
//  Glimmer
//
//  Created by Gemini on 2026/5/25.
//

import SwiftUI
import SwiftData
import CoreHaptics
import GlimmerCoreEngine
import WatchConnectivity

/// 正念暫停視圖：森林療癒系沉浸式介面
struct MindfulPauseView: View {
    // 綁定主分頁狀態
    @Binding var selectedTab: Int
    @Query private var petStates: [PetState]
    
    // MARK: - 狀態管理 (已解耦)
    
    // 1. 流程狀態
    enum MindfulMode: String, CaseIterable {
        case breathing = "正念呼吸"
        case butterflyTap = "蝴蝶拍拍"
        
        var icon: String {
            switch self {
            case .breathing: return "wind"
            case .butterflyTap: return "hand.raised.fill"
            }
        }
        
        var description: String {
            switch self {
            case .breathing: return "找回內心的平靜節奏"
            case .butterflyTap: return "透過雙側刺激安撫神經系統"
            }
        }
    }
    
    @State private var selectedMode: MindfulMode = .breathing
    @Namespace private var modeNamespace
    @State private var isEntryState = true
    @State private var isCountingDown = false
    @State private var countdownRemaining = 3
    @State private var isMindfulnessStarted = false
    
    // 2. 文字引導狀態 (獨立管理)
    @State private var guidanceTitle = ""
    @State private var guidanceSubTitle = ""
    
    // 3. 呼吸光圈動畫狀態 (獨立管理)
    @State private var circleScale: CGFloat = 0.9
    @State private var circleBlur: CGFloat = 20
    @State private var auraOpacity: Double = 0.4
    
    // 4. 背景流體動畫狀態
    @State private var blobOffset1 = CGSize(width: -100, height: -150)
    @State private var blobOffset2 = CGSize(width: 100, height: 150)
    @State private var blobScale: CGFloat = 1.0
    
    @State private var nextIsInhaling = false // 下一次呼吸的狀態
    
    @State private var countdownTimer: Timer?
    @State private var breathingTimer: Timer?
    
    // 核心參數
    private let cycleDuration: TimeInterval = 4.0
    private let forestGreen = Color(red: 0.12, green: 0.28, blue: 0.22)
    private let sageGreen = Color(red: 0.45, green: 0.55, blue: 0.48)
    private let mintLight = Color(red: 0.6, green: 0.8, blue: 0.65)
    private let warmSunlight = Color(red: 0.95, green: 0.9, blue: 0.6)
    
    // 🦋 蝴蝶拍拍專屬顏色
    private let deepOceanBlue = Color(red: 0.05, green: 0.15, blue: 0.3)
    private let butterflyBlue = Color(red: 0.4, green: 0.7, blue: 1.0)

    var body: some View {
        ZStack {
            // --- 背景層 ---
            backgroundLayer
            
            // --- 內容層 ---
            if isEntryState {
                entryView
            } else if isCountingDown {
                countdownView
            } else if isMindfulnessStarted {
                mindfulnessActiveView
            }
        }
        .onChange(of: selectedTab) { oldTab, newTab in
            // 當切換到其他分頁時，主動停止所有正念活動 (iOS 17+ 語法)
            if newTab != 1 {
                cleanUpResources()
                // 重置狀態回入口頁面
                isMindfulnessStarted = false
                isCountingDown = false
                isEntryState = true
                circleScale = 0.9
                guidanceTitle = ""
            }
        }
        .onDisappear(perform: cleanUpResources)
        .navigationBarHidden(true)
        .defensiveWatchAlert(petState: petStates.first)
    }
}

// MARK: - Defensive Extensions
extension View {
    func defensiveWatchAlert(petState: PetState?) -> some View {
        self.alert("牽手訊號中斷", isPresented: Binding(
            get: { petState?.showWatchDisconnectedAlert ?? false },
            set: { petState?.showWatchDisconnectedAlert = $0 }
        )) {
            Button("前往系統設定") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
                petState?.showWatchDisconnectedAlert = false
            }
            Button("直接用手機靜心") {
                petState?.showWatchDisconnectedAlert = false
            }
        } message: {
            Text("小精靈感應不到你的 Apple Watch。請確認手錶的藍牙已開啟並與手機連線，我們才能為你提供雙側刺激觸覺回饋。")
        }
    }
}

// MARK: - 視圖組件擴充

extension MindfulPauseView {
    
    private var backgroundLayer: some View {
        ZStack {
            // 根據模式切換底色
            LinearGradient(
                colors: selectedMode == .breathing ? [forestGreen, sageGreen] : [deepOceanBlue, Color.black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ).ignoresSafeArea()
            
            Circle()
                .fill((selectedMode == .breathing ? mintLight : butterflyBlue).opacity(0.35))
                .frame(width: 450)
                .blur(radius: 75)
                .offset(blobOffset1)
                .scaleEffect(blobScale)
            
            Circle()
                .fill((selectedMode == .breathing ? warmSunlight : Color.blue).opacity(0.25))
                .frame(width: 400)
                .blur(radius: 80)
                .offset(blobOffset2)
                .scaleEffect(1.2 - (blobScale - 1.0))
        }
        .ignoresSafeArea()
        .onAppear(perform: startBackgroundFlow)
    }
    
    private var entryView: some View {
        VStack(spacing: 0) {
            // 1. 頂部小尺寸模式選擇器
            HStack(spacing: 0) {
                ForEach(MindfulMode.allCases, id: \.self) { mode in
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            selectedMode = mode
                        }
                    } label: {
                        Text(mode.rawValue)
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .padding(.vertical, 8)
                            .padding(.horizontal, 20)
                            .background(
                                ZStack {
                                    if selectedMode == mode {
                                        Capsule()
                                            .fill(Color.white.opacity(0.2))
                                            .matchedGeometryEffect(id: "modeTab", in: modeNamespace)
                                    }
                                }
                            )
                            .foregroundColor(selectedMode == mode ? .white : .white.opacity(0.6))
                    }
                }
            }
            .padding(4)
            .background(Capsule().fill(Color.black.opacity(0.15)))
            .padding(.top, 20)
            
            // 2. 可滑動切換的內容區域
            TabView(selection: $selectedMode) {
                ForEach(MindfulMode.allCases, id: \.self) { mode in
                    VStack(spacing: 30) {
                        Image(systemName: mode.icon)
                            .font(.system(size: 80))
                            .foregroundColor(mode == .butterflyTap ? butterflyBlue : mintLight)
                            .shadow(color: mode == .butterflyTap ? butterflyBlue.opacity(0.5) : Color.clear, radius: 10)
                            .frame(height: 120)
                        
                        VStack(spacing: 12) {
                            Text(mode.rawValue)
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                            Text(mode.description)
                                .font(.system(size: 16, weight: .light, design: .rounded))
                                .foregroundColor(.white.opacity(0.8))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 40)
                        }
                        
                        Button(action: startCountdownCeremony) {
                            Text("開始")
                                .font(.headline)
                                .foregroundColor(forestGreen)
                                .padding(.vertical, 16)
                                .padding(.horizontal, 80)
                                .background(Capsule().fill(Color.white))
                        }
                        .padding(.top, 20)
                    }
                    .tag(mode)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never)) // 隱藏分頁點，讓視覺更乾淨
        }
        .transition(.opacity.combined(with: .scale))
    }
    
    private var countdownView: some View {
        Text("\(countdownRemaining)")
            .font(.system(size: 140, weight: .black, design: .rounded))
            .foregroundColor((selectedMode == .breathing ? mintLight : butterflyBlue).opacity(0.9))
            .id(countdownRemaining)
            .transition(.asymmetric(
                insertion: .scale(scale: 1.5).combined(with: .opacity).animation(.spring(response: 0.6, dampingFraction: 0.7)),
                removal: .scale(scale: 0.5).combined(with: .opacity).animation(.easeInOut(duration: 0.3))
            ))
    }
    
    private var mindfulnessActiveView: some View {
        VStack(spacing: 60) {
            // A. 解耦後的文字區域：完全固定位置，僅更換內容
            VStack(spacing: 12) {
                Text(guidanceTitle)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                
                Text(guidanceSubTitle)
                    .font(.system(size: 18, weight: .light, design: .rounded))
            }
            .multilineTextAlignment(.center)
            .frame(width: 350, height: 100)
            .foregroundColor(.white)
            .padding(.top, 80)
            
            Spacer()
            
            // B. 解耦後的核心光圈：由 circleScale 等狀態獨立驅動
            ZStack {
                let activeColor = selectedMode == .breathing ? mintLight : butterflyBlue
                
                Circle().fill(activeColor.opacity(0.2)).frame(width: 280).blur(radius: circleBlur).scaleEffect(circleScale * 1.4)
                Circle().stroke(LinearGradient(colors: [.white.opacity(0.6), activeColor.opacity(0.3)], startPoint: .top, endPoint: .bottom), lineWidth: 2).frame(width: 200).blur(radius: 2).scaleEffect(circleScale * 1.1)
                Circle().fill(.ultraThinMaterial).frame(width: 140).overlay(Circle().stroke(Color.white.opacity(0.2), lineWidth: 0.5)).shadow(color: activeColor.opacity(0.3), radius: 20).scaleEffect(circleScale)
                
                if selectedMode == .breathing {
                    Circle().fill(Color.white).frame(width: 8, height: 8).blur(radius: 2).opacity(auraOpacity)
                } else {
                    Circle().fill(Color.white).frame(width: 12, height: 12).blur(radius: 3).opacity(auraOpacity)
                }
            }
            // 移除 offset 偏移，讓圓圈保持置中
            
            Spacer()
            
            Button(action: endSessionAndReturn) {
                HStack(spacing: 10) { Image(systemName: "xmark"); Text("結束") }
                .font(.system(.subheadline, design: .rounded)).foregroundColor(.white.opacity(0.7)).padding(.vertical, 12).padding(.horizontal, 30).background(Capsule().stroke(Color.white.opacity(0.3), lineWidth: 1))
            }
            .padding(.bottom, 60)
        }
        .transition(.opacity)
    }
}

// MARK: - 邏輯處理擴充

extension MindfulPauseView {
    
    private func startBackgroundFlow() {
        withAnimation(.easeInOut(duration: 14.0).repeatForever(autoreverses: true)) {
            blobOffset1 = CGSize(width: 120, height: 100); blobOffset2 = CGSize(width: -100, height: -80); blobScale = 1.15
        }
    }
    
    private func startCountdownCeremony() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation { isEntryState = false; isCountingDown = true; countdownRemaining = 3 }
        
        // 🚀 提前通知手錶：倒數開始時即嘗試喚醒並切換模式
        if selectedMode == .butterflyTap {
            let session = WCSession.default
            if session.activationState == .activated {
                let statusMsg = ["status": "enterButterflyMode"]
                
                // A. 嘗試即時喚醒
                if session.isReachable {
                    session.sendMessage(statusMsg, replyHandler: nil, errorHandler: nil)
                }
                
                // B. 強制背景喚醒佇列 (這才是解決手錶 App 沒開的關鍵)
                session.transferUserInfo(statusMsg)
            } else {
                WCSession.default.activate()
            }
        }
        
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            DispatchQueue.main.async {
                if countdownRemaining > 1 {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation { countdownRemaining -= 1 }
                } else {
                    countdownTimer?.invalidate(); countdownTimer = nil
                    
                    // 💡 預先設定第一輪吸氣文字
                    guidanceTitle = selectedMode == .breathing ? "慢慢吸氣..." : "準備開始"
                    guidanceSubTitle = selectedMode == .breathing ? "感受胸腔與自然的連結" : "感受雙手的溫柔節奏"
                    
                    UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                    withAnimation(.easeInOut(duration: 1.0)) { isCountingDown = false; isMindfulnessStarted = true }
                    
                    // 啟動首輪吸氣動畫
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        if selectedMode == .breathing {
                            triggerBreatheStep(inhaling: true)
                        }
                        startBreathingEngine()
                    }
                }
            }
        }
    }
    
    private func startBreathingEngine() {
        nextIsInhaling = false // 下一輪為呼氣
        
        // 根據模式設定循環時間
        let interval = selectedMode == .breathing ? cycleDuration : 0.6 // 蝴蝶拍拍頻率加速至 0.6 秒一次拍打
        
        breathingTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
            DispatchQueue.main.async {
                if selectedMode == .breathing {
                    triggerBreatheStep(inhaling: nextIsInhaling)
                    nextIsInhaling.toggle()
                } else {
                    // 蝴蝶拍拍邏輯：切換左右
                    triggerButterflyStep(isLeft: nextIsInhaling)
                    nextIsInhaling.toggle()
                }
            }
        }
    }
    
    /// 💡 核心：解耦後的步驟觸發器 - 正念呼吸
    private func triggerBreatheStep(inhaling: Bool) {
        guidanceTitle = inhaling ? "慢慢吸氣..." : "緩緩吐氣..."
        guidanceSubTitle = inhaling ? "感受胸腔與自然的連結" : "釋放所有的數位焦慮"
        
        withAnimation(.easeInOut(duration: cycleDuration)) {
            circleScale = inhaling ? 1.3 : 0.9
            circleBlur = inhaling ? 40 : 20
            auraOpacity = inhaling ? 0.8 : 0.4
        }
        
        if inhaling {
            HapticManager.shared.playInhaleHaptic(duration: cycleDuration)
        } else {
            HapticManager.shared.playExhaleHaptic(duration: cycleDuration)
        }
    }
    
    /// 💡 核心：解耦後的步驟觸發器 - 蝴蝶拍拍
    private func triggerButterflyStep(isLeft: Bool) {
        guidanceTitle = isLeft ? "左側拍打" : "右側拍打"
        guidanceSubTitle = "閉上眼，感受節奏在雙肩律動"
        
        let cycle = isLeft ? 0.0 : 0.5
        
        // 1. 觸發底層硬體通訊
        try? GlimmerWatchConnectManager.shared.triggerBilateralHapticStimulation(cycle: cycle)
        
        // 2. 本地端觸覺補償 (iPhone)
        if isLeft {
            HapticManager.shared.playDoublePulseHaptic()
        }
        
        // 3. 視覺回饋：脈動效果 (同步物理震動位置)
        // 🚀 邏輯修正：當 isLeft 為真時手機端才跳動，為假時則不跳動（留給手錶跳動）
        if isLeft {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.5)) {
                circleScale = 1.2
                auraOpacity = 0.9
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.spring()) {
                    circleScale = 1.0
                    auraOpacity = 0.5
                }
            }
        }
    }
    
    private func endSessionAndReturn() {
        // 通知手錶退出模式
        if selectedMode == .butterflyTap {
            let session = WCSession.default
            if session.activationState == .activated {
                session.sendMessage(["status": "exitMode"], replyHandler: nil, errorHandler: nil)
            }
        }
        
        cleanUpResources()
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
            isMindfulnessStarted = false
            isEntryState = true
            circleScale = 0.9
            guidanceTitle = ""
        }
    }
    
    private func cleanUpResources() {
        countdownTimer?.invalidate(); countdownTimer = nil
        breathingTimer?.invalidate(); breathingTimer = nil
        HapticManager.shared.stopHaptics()
    }
}

#Preview {
    MindfulPauseView(selectedTab: .constant(1))
}
