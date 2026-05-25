//
//  ChatSheetView.swift
//  Glimmer
//

import SwiftUI
import SwiftData

struct ChatMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
}

struct ChatSheetView: View {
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
    @State private var showErrorAlert: Bool = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // 對話紀錄區域
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 15) {
                            ForEach(messages) { message in
                                chatBubble(for: message)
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
            .alert("對話出現問題", isPresented: $showErrorAlert) {
                Button("確定", role: .cancel) { }
            } message: {
                Text(errorMessage ?? "未知錯誤，請檢查網路或金鑰設定。")
            }
        }
    }
    
    // MARK: - Subviews
    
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
    
    // MARK: - Logic
    
    private func sendMessage() {
        let userText = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !userText.isEmpty && !isLoading else { return }
        
        // 獲取目前上下文數據
        let currentMood = moods.first?.moodType
        let currentPetForm = petStates.first?.petType ?? "初生小精靈"
        
        isLoading = true
        let userMessage = ChatMessage(text: userText, isUser: true)
        messages.append(userMessage)
        inputText = "" 
        
        Task {
            do {
                // 調用更新後的 Service，注入 SwiftData 數據
                let responseText = try await chatService.sendMessage(
                    userText,
                    latestMood: currentMood,
                    petType: currentPetForm
                )
                
                let aiMessage = ChatMessage(text: responseText, isUser: false)
                messages.append(aiMessage)
                isLoading = false
            } catch {
                errorMessage = error.localizedDescription
                showErrorAlert = true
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

#Preview {
    ChatSheetView()
        .modelContainer(for: [MoodRecord.self, PetState.self], inMemory: true)
}
