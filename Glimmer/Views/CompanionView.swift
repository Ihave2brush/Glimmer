//
//  CompanionView.swift
//  Glimmer
//

import SwiftUI
import SwiftData
import CoreHaptics

struct CompanionView: View {
    @Binding var selectedTab: Int
    
    // MARK: - Persistence
    @Environment(\.modelContext) private var modelContext
    @Query private var petStates: [PetState]
    @Query(sort: \MoodRecord.timestamp, order: .reverse) private var moods: [MoodRecord]
    
    // MARK: - AppStorage Settings
    @AppStorage("userName") private var userName: String = "使用者"
    @AppStorage("selectedPetType") private var selectedPetType: String = "小光芒"
    
    // MARK: - Local State
    @State private var isBreathing = false
    @State private var isTapped = false
    @State private var showFloatingText = false
    @State private var showChatSheet = false
    @State private var isShowingSettings = false
    
    // 核心修正：增加本地狀態以確保 UI 立即重繪
    @State private var lastMoodLabel: String? = nil
    
    var body: some View {
        NavigationStack {
            ZStack {
                backgroundGradient.ignoresSafeArea()
                
                VStack(spacing: 20) {
                    Spacer()
                    petInteractionArea
                    moodCheckInArea
                    Spacer()
                    chatButton.padding(.bottom, 30)
                }
            }
            .preferredColorScheme(.light)
            .navigationTitle("日常陪伴")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { isShowingSettings = true }) {
                        Image(systemName: "gearshape").foregroundColor(.blue)
                    }
                }
            }
            .sheet(isPresented: $isShowingSettings) { SettingsView() }
            .sheet(isPresented: $showChatSheet) {
                ChatSheetView(selectedTab: $selectedTab)
                    .presentationDetents([.medium, .large])
            }
            .onAppear {
                startBreathingAnimation()
                ensurePetStateExists()
                // 啟動時同步最新心情到 UI 狀態
                self.lastMoodLabel = moods.first?.moodType
            }
        }
    }
    
    // MARK: - Subviews
    
    private var moodCheckInArea: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("你現在的感覺如何？")
                    .font(.system(.headline, design: .rounded))
                Spacer()
                if let mood = lastMoodLabel {
                    Text("當前心情：\(mood)")
                        .font(.caption)
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.blue))
                }
            }
            .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 15) {
                    moodButton(emoji: "😊", label: "快樂")
                    moodButton(emoji: "😐", label: "一般")
                    moodButton(emoji: "😰", label: "焦慮")
                    moodButton(emoji: "😴", label: "疲憊")
                    moodButton(emoji: "💢", label: "生氣")
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical, 16)
        .background(Color.white.opacity(0.6))
        .cornerRadius(24)
        .padding(.horizontal)
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
    
    private func moodButton(emoji: String, label: String) -> some View {
        Button(action: {
            saveMoodRecord(type: label)
        }) {
            VStack(spacing: 8) {
                Text(emoji).font(.system(size: 32))
                Text(label)
                    .font(.system(.caption, design: .rounded))
                    .fontWeight(.medium)
                    .foregroundColor(lastMoodLabel == label ? .blue : .primary)
            }
            .frame(width: 70, height: 90)
            .background(lastMoodLabel == label ? Color.blue.opacity(0.15) : Color.blue.opacity(0.05))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(lastMoodLabel == label ? Color.blue : Color.clear, lineWidth: 2)
            )
        }
    }
    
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
                if showFloatingText {
                    Text("友情值 +5")
                        .font(.system(.headline, design: .rounded))
                        .foregroundColor(.orange)
                        .offset(y: -120)
                        .transition(.asymmetric(
                            insertion: .move(edge: .bottom).combined(with: .opacity),
                            removal: .move(edge: .top).combined(with: .opacity)
                        ))
                }
                
                Circle()
                    .fill(petGradient)
                    .frame(width: 180, height: 180)
                    .shadow(color: petThemeColor.opacity(0.5), radius: 20)
                    .scaleEffect(isBreathing ? 1.05 : 0.95)
                    .scaleEffect(isTapped ? 1.2 : 1.0)
                    .overlay(Text(petEmoji).font(.system(size: 60)))
                    .onTapGesture { handlePetTap() }
            }
            
            Text("你好，\(userName)！")
                .font(.system(.title2, design: .rounded))
                .fontWeight(.bold)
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
    
    private func saveMoodRecord(type: String) {
        let newRecord = MoodRecord(
            timestamp: Date(),
            moodType: type,
            emotionScore: 0.5,
            notes: "透過主頁記錄心情"
        )
        modelContext.insert(newRecord)
        try? modelContext.save()
        
        // 立即更新 UI 狀態
        withAnimation(.spring()) {
            self.lastMoodLabel = type
        }
        
        triggerHapticFeedback(style: .light)
        print("✅ 心情記錄成功：\(type)")
    }
    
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
        triggerHapticFeedback(style: .heavy)
        withAnimation(.spring(response: 0.15, dampingFraction: 0.4)) { isTapped = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(.spring()) { isTapped = false }
        }
        withAnimation { showFloatingText = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            withAnimation { showFloatingText = false }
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
            let newState = PetState(currentLevel: 1, petType: selectedPetType, friendshipPoints: 0)
            modelContext.insert(newState)
            try? modelContext.save()
        }
    }
    
    private func updatePetFriendship() {
        if let pet = petStates.first {
            pet.friendshipPoints += 5
            pet.lastInteractionTime = .now
            if pet.friendshipPoints >= pet.currentLevel * 100 {
                pet.currentLevel += 1
            }
            try? modelContext.save()
        }
    }
}

// MARK: - SettingsView
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var petStates: [PetState]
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
                        Text("你的暱稱"); Spacer()
                        TextField("請輸入名稱", text: $userName).multilineTextAlignment(.trailing)
                    }
                }
                
                Section(header: Text("通知提醒")) {
                    Toggle("每日陪伴提醒", isOn: $isNotificationEnabled)
                        .onChange(of: isNotificationEnabled) { _, newValue in
                            updateNotificationSchedule()
                        }
                    if isNotificationEnabled {
                        DatePicker("提醒時間", selection: reminderTime, displayedComponents: .hourAndMinute)
                            .onChange(of: reminderTimeInternal) { _, _ in
                                updateNotificationSchedule()
                            }
                    }
                }
                Section(header: Text("小寵物形態")) {
                    Picker("選擇形態", selection: $selectedPetType) {
                        ForEach(["小光芒", "小水滴", "小星火"], id: \.self) { type in Text(type).tag(type) }
                    }
                    .pickerStyle(.inline)
                }
            }
            .navigationTitle("個性化設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }.fontWeight(.bold)
                }
            }
        }
    }
    
    private func updateNotificationSchedule() {
        if isNotificationEnabled {
            let date = Date(timeIntervalSince1970: reminderTimeInternal)
            NotificationManager.shared.scheduleDailyReminder(at: date)
            print("🔔 [Settings] 已預約每日提醒：\(date.formatted(date: .omitted, time: .shortened))")
        } else {
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["daily_reminder"])
            print("🔕 [Settings] 已取消每日提醒")
        }
    }
}

#Preview {
    CompanionView(selectedTab: .constant(0))
        .modelContainer(for: [PetState.self, MoodRecord.self], inMemory: true)
}
