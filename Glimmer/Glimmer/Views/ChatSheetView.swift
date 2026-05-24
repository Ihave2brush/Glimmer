//
//  ChatSheetView.swift
//  Glimmer
//

import SwiftUI

struct ChatMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
}

struct ChatSheetView: View {
    @Environment(\.dismiss) private var dismiss
    
    // 使用 @StateObject 確保 ObservableObject 生命週期正確，避免視圖重新整理時重複初始化服務
    @StateObject private var chatService = GeminiChatService()
    
    @State private var messages: [ChatMessage] = [
        ChatMessage(text: "你好呀！我是你的心靈小精靈，今天過得還好嗎？不論是開心的事還是煩惱，都可以跟我分享喔。", isUser: false)
    ]
    @State private var inputText: String = ""
    
    // 實作完美的發送狀態鎖：控制 API 呼叫狀態與 UI 禁用
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    @State private var showErrorAlert: Bool = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // 1. 對話紀錄區域
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 15) {
                            ForEach(messages) { message in
                                chatBubble(for: message)
                            }
                            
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
                    // 僅在訊息數量變動或開始載入時滾動，不包含任何 API 呼叫邏輯
                    // 使用 iOS 17+ 的現代 onChange 語法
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
                
                // 2. 輸入區域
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
            // 嚴格限制 API 觸發點：TextField 僅做 UI 綁定，絕不包含變動偵測 API 呼叫
            TextField("想對小精靈說什麼呢？", text: $inputText)
                .padding(10)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(10)
                .disabled(isLoading) // 載入中禁用，防止打字中斷或重複提交
                .onSubmit {
                    sendMessage() // 僅在按下 Enter 鍵時觸發發送邏輯
                }
            
            // 點擊發送按鈕觸發
            Button(action: sendMessage) {
                Image(systemName: "paperplane.fill")
                    .font(.system(size: 20))
                    .foregroundColor(isSendButtonDisabled ? .gray : .blue)
            }
            .disabled(isSendButtonDisabled) // 載入中或輸入為空時鎖定按鈕
        }
        .padding()
    }
    
    private var isSendButtonDisabled: Bool {
        inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading
    }
    
    // MARK: - Logic
    
    /// 統一的發送邏輯，嚴格實作狀態鎖以防重複觸發
    private func sendMessage() {
        let userText = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // 【第一道鎖】嚴格檢查：若正在載入中、或是輸入內容為空，則絕對不啟動任務
        guard !userText.isEmpty && !isLoading else { return }
        
        // 1. 立即進入載入鎖定狀態並清空輸入框
        isLoading = true
        let userMessage = ChatMessage(text: userText, isUser: true)
        messages.append(userMessage)
        inputText = "" 
        
        // 2. 啟動非同步任務
        Task {
            do {
                let responseText = try await chatService.sendMessage(userText)
                let aiMessage = ChatMessage(text: responseText, isUser: false)
                
                // 成功獲取回覆後，更新 UI 並解除 isLoading 鎖
                messages.append(aiMessage)
                isLoading = false
            } catch {
                // 捕捉錯誤，顯示 Alert 並解除鎖定以便使用者重試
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
}
