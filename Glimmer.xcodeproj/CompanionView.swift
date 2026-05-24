//
//  CompanionView.swift
//  Glimmer
//

import SwiftUI
import SwiftData
import CoreHaptics

struct CompanionView: View {
    // MARK: - Persistence
    @Environment(\.modelContext) private var modelContext
    @Query private var petStates: [PetState]
    
    // MARK: - AppStorage Settings
    @AppStorage("userName") private var userName: String = "使用者"
    @AppStorage("isNotificationEnabled") private var isNotificationEnabled: Bool = true
    @AppStorage("selectedPetType") private var selectedPetType: String = "小光芒"
    @AppStorage("reminderTime") private var reminderTimeInternal: Double = Date().timeIntervalSince1970 // AppStorage doesn't support Date directly without extension, using Double
    
    // Computed property for reminderTime
    private var reminderTime: Binding<Date> {
        Binding(
            get: { Date(timeIntervalSince1970: reminderTimeInternal) },
            set: { reminderTimeInternal = $0.timeIntervalSince1970 }
        )
    }
    
    // MARK: - Local State
    @State private var isBreathing = false
    @State private var isTapped = false
    @State private var showFloatingText = false
    @State private var showChatSheet = false
    @State private var isSettingsExpanded = false
    
    // MARK: - Managers
    private let notificationManager = NotificationManager.shared
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background Gradient
                LinearGradient(
                    gradient: Gradient(colors: [Color.blue.opacity(0.3), Color.white]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 20) {
                    // 1. 個性化微調設定
                    settingsSection
                        .padding(.horizontal)
                    
                    Spacer()
                    
                    // 2. 寵物互動區域
                    petInteractionArea
                    
                    Spacer()
                    
                    // 3. 對話入口
                    chatButton
                        .padding(.bottom, 30)
                }
            }
            .navigationTitle("日常陪伴")
            .sheet(isPresented: $showChatSheet) {
                NavigationStack {
                    VStack {
                        Text("Gemini 對話即將在此串接")
                            .font(.headline)
                        Text("與你的小夥伴聊聊吧！")
                            .foregroundColor(.secondary)
                    }
                    .navigationTitle("心靈對話")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("關閉") { showChatSheet = false }
                        }
                    }
                }
                .presentationDetents([.medium, .large])
            }
            .onAppear {
                startBreathingAnimation()
                ensurePetStateExists()
            }
        }
    }
    
    // MARK: - Subviews
    
    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("個性化微調", systemImage: "gearshape.fill")
                    .font(.headline)
                Spacer()
                Button(action: { withAnimation(.spring()) { isSettingsExpanded.toggle() } }) {
                    Image(systemName: isSettingsExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(.blue)
                }
            }
            
            if isSettingsExpanded {
                VStack(spacing: 15) {
                    HStack {
                        Text("你的暱稱")
                        TextField("請輸入名稱", text: $userName)
                            .textFieldStyle(.roundedBorder)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    Toggle("每日陪伴提醒", isOn: $isNotificationEnabled)
                        .onChange(of: isNotificationEnabled) { _, newValue in
                            if newValue {
                                notificationManager.requestAuthorization()
                            }
                        }
                    
                    Picker("小寵物外觀", selection: $selectedPetType) {
                        ForEach(["小光芒", "小水滴", "小星火"], id: \.self) { type in
                            Text(type).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    DatePicker("提醒時間", selection: reminderTime, displayedComponents: .hourAndMinute)
                }
                .padding()
                .background(Color.white.opacity(0.8))
                .cornerRadius(12)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding()
        .background(Color.white.opacity(0.5))
        .cornerRadius(15)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
    
    private var petInteractionArea: some View {
        VStack {
            ZStack {
                // Floating Text Effect
                if showFloatingText {
                    Text("友情值 +5")
                        .font(.system(.headline, design: .rounded))
                        .foregroundColor(.orange)
                        .fontWeight(.bold)
                        .offset(y: -120)
                        .transition(.asymmetric(
                            insertion: .move(edge: .bottom).combined(with: .opacity),
                            removal: .move(edge: .top).combined(with: .opacity)
                        ))
                }
                
                // Pet Shape (MVP Placeholder)
                Circle()
                    .fill(petGradient)
                    .frame(width: 180, height: 180)
                    .shadow(color: petShadowColor.opacity(0.5), radius: 20)
                    .scaleEffect(isBreathing ? 1.05 : 0.95)
                    .scaleEffect(isTapped ? 1.2 : 1.0)
                    .overlay(
                        Text(petEmoji)
                            .font(.system(size: 60))
                    )
                    .onTapGesture {
                        handlePetTap()
                    }
            }
            
            Text("你好，\(userName)！")
                .font(.title2)
                .fontWeight(.medium)
                .padding(.top, 20)
            
            if let pet = petStates.first {
                Text("友情值：\(pet.friendshipPoints) | 等級：\(pet.currentLevel)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
    }
    
    private var chatButton: some View {
        Button(action: {
            triggerHapticFeedback(style: .soft)
            showChatSheet = true
        }) {
            HStack {
                Image(systemName: "bubble.left.and.bubble.right.fill")
                Text("開啟心靈對話")
            }
            .font(.headline)
            .foregroundColor(.white)
            .padding(.vertical, 15)
            .padding(.horizontal, 40)
            .background(
                Capsule()
                    .fill(LinearGradient(colors: [.blue, .cyan], startPoint: .leading, endPoint: .trailing))
            )
            .shadow(color: .blue.opacity(0.3), radius: 10, y: 5)
        }
    }
    
    // MARK: - Logic & Helpers
    
    private var petGradient: LinearGradient {
        switch selectedPetType {
        case "小水滴":
            return LinearGradient(colors: [.blue, .cyan], startPoint: .top, endPoint: .bottom)
        case "小星火":
            return LinearGradient(colors: [.orange, .red], startPoint: .top, endPoint: .bottom)
        default:
            return LinearGradient(colors: [.yellow, .orange], startPoint: .top, endPoint: .bottom)
        }
    }
    
    private var petShadowColor: Color {
        switch selectedPetType {
        case "小水滴": return .blue
        case "小星火": return .red
        default: return .yellow
        }
    }
    
    private var petEmoji: String {
        switch selectedPetType {
        case "小水滴": return "💧"
        case "小星火": return "🔥"
        default: return "✨"
        }
    }
    
    private func startBreathingAnimation() {
        withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
            isBreathing = true
        }
    }
    
    private func handlePetTap() {
        triggerHapticFeedback(style: .medium)
        
        // 彈性動畫
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
            isTapped = true
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation(.spring()) {
                isTapped = false
            }
        }
        
        // 友情值特效
        withAnimation {
            showFloatingText = true
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation {
                showFloatingText = false
            }
        }
        
        // 更新 SwiftData
        updatePetFriendship()
    }
    
    private func triggerHapticFeedback(style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }
    
    private func ensurePetStateExists() {
        if petStates.isEmpty {
            let newState = PetState(currentLevel: 1, friendshipPoints: 0)
            modelContext.insert(newState)
        }
    }
    
    private func updatePetFriendship() {
        if let pet = petStates.first {
            pet.friendshipPoints += 5
            pet.lastInteractionTime = .now
            
            // 簡單升級邏輯
            if pet.friendshipPoints >= pet.currentLevel * 100 {
                pet.currentLevel += 1
            }
        }
    }
}

#Preview {
    CompanionView()
        .modelContainer(for: [PetState.self], inMemory: true)
}
