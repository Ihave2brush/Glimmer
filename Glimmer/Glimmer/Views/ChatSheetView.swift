//
//  ChatSheetView.swift
//  Glimmer
//

import SwiftUI
import SwiftData
import GlimmerCoreEngine

struct ChatMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
}

struct ChatSheetView: View {
    @Binding var selectedTab: Int
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    // 1. 動態讀取數據：按時間倒序撈出最新心情
    @Query(sort: \MoodRecord.timestamp, order: .reverse) private var moods: [MoodRecord]
    // 撈出寵物形態
    @Query private var petStates: [PetState]
    
    @StateObject private var chatService = GeminiChatService()
    
    @State private var messages: [ChatMessage] = [
        ChatMessage(text: "你好呀！我是你的心靈小精靈，今天過得還好嗎？不論是開心的事還是煩惱，都可以跟我分享喔。", isUser: false)
    ]
    @State private var inputText: String = ""
    
    // UI 狀態鎖
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // 對話紀錄區域
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 15) {
                            ForEach(messages) { message in
                                chatBubble(for: message)
                                    .transition(.asymmetric(insertion: .opacity.combined(with: .move(edge: .bottom)), removal: .opacity))
                            }
                            
                            // Loading Indicator
                            if isLoading {
                                HStack {
                                    ProgressView()
                                        .padding()
                                    Spacer()
                                }
                                .id("loadingIndicator")
                            }
                        }
                        .padding()
                    }
                    .onChange(of: messages.count) {
                        scrollToBottom(proxy: proxy)
                    }
                    .onChange(of: isLoading) { _, loading in
                        if loading {
                            scrollToBottom(proxy: proxy)
                        }
                    }
                }
                
                Divider()
                
                // 輸入區域
                inputArea
            }
            .navigationTitle("心靈對話")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("關閉") { dismiss() }
                }
            }
            .defensiveNetworkAlert(petState: petStates.first, isLoading: $isLoading, selectedTab: $selectedTab, dismiss: dismiss)
        }
    }
}

// MARK: - Subviews & Logic
extension ChatSheetView {
    
    private func chatBubble(for message: ChatMessage) -> some View {
        HStack {
            if message.isUser { Spacer() }
            
            Text(message.text)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(message.isUser ? Color.blue : Color.gray.opacity(0.15))
                .foregroundColor(message.isUser ? .white : .primary)
                .cornerRadius(20)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 280, alignment: message.isUser ? .trailing : .leading)
            
            if !message.isUser { Spacer() }
        }
    }
    
    private var inputArea: some View {
        HStack(spacing: 12) {
            TextField("想對小精靈說什麼呢？", text: $inputText)
                .padding(10)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(10)
                .disabled(isLoading)
                .onSubmit {
                    sendMessage()
                }
            
            Button(action: sendMessage) {
                if isLoading {
                    ProgressView()
                        .frame(width: 20, height: 20)
                } else {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 20))
                        .foregroundColor(isSendButtonDisabled ? .gray : .blue)
                }
            }
            .disabled(isSendButtonDisabled)
        }
        .padding()
    }
    
    private var isSendButtonDisabled: Bool {
        inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading
    }
    
    private func sendMessage() {
        let userText = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !userText.isEmpty && !isLoading else { return }
        
        // 獲取目前上下文數據
        let currentMood = moods.first?.moodType
        let currentPetForm = petStates.first?.petType ?? "初生小精靈"
        
        isLoading = true
        let userMessage = ChatMessage(text: userText, isUser: true)
        withAnimation(.spring()) {
            messages.append(userMessage)
        }
        inputText = "" 
        
        Task {
            do {
                // 調用全新的分析與發送管線 (Triple-Tier)
                let responseText = try await chatService.analyzeAndSendMessage(
                    userText,
                    latestMood: currentMood,
                    petType: currentPetForm
                )
                
                // 獲取分析結果以回寫健康數據（此處簡化邏輯，若回文長則視為深度對話）
                if responseText.count > 150 {
                    try? await GlimmerHealthManager.shared.writeMentalHealthState(valence: 0.4, note: "完成深度 AI 心靈引導")
                }
                
                withAnimation(.easeIn(duration: 0.3)) {
                    let aiMessage = ChatMessage(text: responseText, isUser: false)
                    messages.append(aiMessage)
                    isLoading = false
                }
            } catch {
                errorMessage = error.localizedDescription
                petStates.first?.showNetworkErrorAlert = true
                isLoading = false
            }
        }
    }
    
    private func scrollToBottom(proxy: ScrollViewProxy) {
        withAnimation {
            if let lastMessage = messages.last {
                proxy.scrollTo(lastMessage.id, anchor: .bottom)
            }
        }
    }
}

// MARK: - Defensive Extensions
extension View {
    func defensiveNetworkAlert(petState: PetState?, isLoading: Binding<Bool>, selectedTab: Binding<Int>, dismiss: DismissAction) -> some View {
        self.alert("微光訊號暫時迷航", isPresented: Binding(
            get: { petState?.showNetworkErrorAlert ?? false },
            set: { petState?.showNetworkErrorAlert = $0 }
        )) {
            Button("留在原處") {
                isLoading.wrappedValue = false
                petState?.showNetworkErrorAlert = false
            }
            Button("切換至本地靜心") {
                isLoading.wrappedValue = false
                petState?.showNetworkErrorAlert = false
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    selectedTab.wrappedValue = 1
                }
            }
        } message: {
            Text("目前無法連接到雲端小精靈。別擔心，深呼吸一下，你可以先使用本地的靜心功能，或是檢查網路連線。")
        }
    }
}

#Preview {
    ChatSheetView(selectedTab: .constant(0))
        .modelContainer(for: [MoodRecord.self, PetState.self], inMemory: true)
}
