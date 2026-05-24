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
    
    // MARK: - AppStorage Settings (Maintained for logic, UI moved to SettingsView)
    @AppStorage("userName") private var userName: String = "使用者"
    @AppStorage("selectedPetType") private var selectedPetType: String = "小光芒"
    
    // MARK: - Local State
    @State private var isBreathing = false
    @State private var isTapped = false
    @State private var showFloatingText = false
    @State private var showChatSheet = false
    @State private var isShowingSettings = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background Gradient
                backgroundGradient
                    .ignoresSafeArea()
                
                VStack {
                    Spacer()
                    
                    // 1. 寵物互動區域
                    petInteractionArea
                    
                    Spacer()
                    
                    // 2. 對話入口
                    chatButton
                        .padding(.bottom, 30)
                }
            }
            .navigationTitle("日常陪伴")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { isShowingSettings = true }) {
                        Image(systemName: "gearshape")
                            .foregroundColor(.blue)
                    }
                }
            }
            .sheet(isPresented: $isShowingSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showChatSheet) {
                chatSheetContent
            }
            .onAppear {
                startBreathingAnimation()
                ensurePetStateExists()
            }
        }
    }
    
    // MARK: - Subviews
    
    private var backgroundGradient: some View {
        LinearGradient(
            gradient: Gradient(colors: [petThemeColor.opacity(0.2), .white]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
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
                    .shadow(color: petThemeColor.opacity(0.5), radius: 20)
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
    
    private var chatSheetContent: some View {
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
    
    // MARK: - Logic & Helpers
    
    private var petThemeColor: Color {
        switch selectedPetType {
        case "小水滴": return .blue
        case "小星火": return .red
        default: return .yellow
        }
    }
    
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
        
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
            isTapped = true
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation(.spring()) {
                isTapped = false
            }
        }
        
        withAnimation {
            showFloatingText = true
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation {
                showFloatingText = false
            }
        }
        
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
            if pet.friendshipPoints >= pet.currentLevel * 100 {
                pet.currentLevel += 1
            }
        }
    }
}

// MARK: - SettingsView

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    
    @AppStorage("userName") private var userName: String = "使用者"
    @AppStorage("isNotificationEnabled") private var isNotificationEnabled: Bool = true
    @AppStorage("selectedPetType") private var selectedPetType: String = "小光芒"
    @AppStorage("reminderTime") private var reminderTimeInternal: Double = Date().timeIntervalSince1970
    
    private var reminderTime: Binding<Date> {
        Binding(
            get: { Date(timeIntervalSince1970: reminderTimeInternal) },
            set: { reminderTimeInternal = $0.timeIntervalSince1970 }
        )
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("基本設定")) {
                    HStack {
                        Text("你的暱稱")
                        Spacer()
                        TextField("請輸入名稱", text: $userName)
                            .multilineTextAlignment(.trailing)
                    }
                }
                
                Section(header: Text("通知提醒")) {
                    Toggle("每日陪伴提醒", isOn: $isNotificationEnabled)
                    if isNotificationEnabled {
                        DatePicker("提醒時間", selection: reminderTime, displayedComponents: .hourAndMinute)
                    }
                }
                
                Section(header: Text("小寵物形態")) {
                    Picker("選擇形態", selection: $selectedPetType) {
                        ForEach(["小光芒", "小水滴", "小星火"], id: \.self) { type in
                            Text(type).tag(type)
                        }
                    }
                    .pickerStyle(.inline)
                }
            }
            .navigationTitle("個性化設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}

#Preview {
    CompanionView()
        .modelContainer(for: [PetState.self], inMemory: true)
}
