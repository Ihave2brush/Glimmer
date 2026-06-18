//
//  MuseumReflectionView.swift
//  Glimmer
//
//  Created by Gemini on 2026/5/25.
//

import SwiftUI
import Photos
import SwiftData
import PhotosUI
import GlimmerCoreEngine

/// 引導式內省卡片：結合 Edge AI 標籤提取與「時間對齊」的歷史心情
struct MuseumReflectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    // 💡 獲取所有歷史心情記錄
    @Query(sort: \MoodRecord.timestamp, order: .reverse) private var moods: [MoodRecord]
    
    @Query private var petStates: [PetState]
    @AppStorage("selectedPetType") private var selectedPetType: String = "小水滴"
    
    let photoIdentifier: String
    let pickerItem: PhotosPickerItem?
    
    @State private var dynamicPromptQuestion: String = "正在喚醒當時的記憶..."
    @State private var reflectionText: String = ""
    @State private var uiImage: UIImage? = nil
    @State private var fallbackImageData: Data? = nil
    @State private var isSaving: Bool = false
    @State private var isLoadingQuestion: Bool = true
    
    @FocusState private var isInputFocused: Bool
    
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.98, green: 0.96, blue: 1.0), Color(red: 1.0, green: 0.94, blue: 0.96)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            .onTapGesture {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
            
            VStack(spacing: 0) {
                mainContentScroll
                saveButtonFooter
            }
        }
        .navigationTitle("喚醒回憶")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .task {
            await loadMainImage()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                isInputFocused = true
            }
        }
    }
    
    // MARK: - Subviews
    
    private var mainContentScroll: some View {
        ScrollView {
            VStack(spacing: 24) {
                photoCardSection
                reflectionFormSection
                Spacer(minLength: 120)
            }
        }
    }
    
    @ViewBuilder
    private var photoCardSection: some View {
        ZStack {
            if let displayImage = uiImage {
                Image(uiImage: displayImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(uiColor: .secondarySystemGroupedBackground))
                    .frame(height: 250)
                    .overlay(ProgressView())
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
    }
    
    @ViewBuilder
    private var reflectionFormSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles.rectangle.stack.fill")
                    .foregroundColor(.accentColor)
                Text("時光對話")
                    .font(.headline)
            }
            
            if isLoadingQuestion {
                HStack {
                    ProgressView().padding(.trailing, 8)
                    Text("正在讀取當時的心境...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            } else {
                Text(dynamicPromptQuestion)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineSpacing(6)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            }
            
            ZStack(alignment: .topLeading) {
                if reflectionText.isEmpty {
                    Text("寫下你對這段時光的想法...")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .padding(.top, 12)
                        .padding(.leading, 12)
                        .allowsHitTesting(false)
                }
                
                TextEditor(text: $reflectionText)
                    .font(.body)
                    .focused($isInputFocused)
                    .frame(minHeight: 180)
                    .padding(8)
                    .background(Color(uiColor: .secondarySystemGroupedBackground))
                    .cornerRadius(12)
            }
        }
        .padding(20)
        .background(RoundedRectangle(cornerRadius: 24).fill(.white.opacity(0.7)).background(.ultraThinMaterial))
        .padding(.horizontal, 20)
    }
    
    private var saveButtonFooter: some View {
        VStack(spacing: 0) {
            Divider()
            Button { archiveMemory() } label: {
                HStack {
                    if isSaving { ProgressView().tint(.white) }
                    else { Text("存入回憶博物館").fontWeight(.bold) }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(reflectionText.isEmpty || isLoadingQuestion ? Color.gray.opacity(0.3) : Color.accentColor)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            .disabled(reflectionText.isEmpty || isSaving || isLoadingQuestion)
            .padding(20)
            .background(Color(uiColor: .systemBackground))
        }
    }
    
    // MARK: - Logic
    
    private func loadMainImage() async {
        print("🚩 [MuseumView] 開始載入影像...")
        let loadedImage = await PhotoKitService.shared.loadImage(by: photoIdentifier)
        
        // 1. 獲取相片拍攝日期
        let creationDate = PhotoKitService.shared.fetchCreationDate(for: photoIdentifier) ?? .now
        
        // 2. 尋找當天最接近的心情
        let historicalMood = findMoodClosest(to: creationDate)
        
        await MainActor.run {
            self.uiImage = loadedImage
        }
        
        if self.uiImage == nil, let pickerItem = pickerItem {
            if let data = try? await pickerItem.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                await MainActor.run { self.uiImage = image }
            }
        }
        
        guard let image = self.uiImage else {
            await MainActor.run {
                self.dynamicPromptQuestion = "這張照片似乎無法讀取，但你仍可以紀錄此刻的心情。"
                self.isLoadingQuestion = false
            }
            return
        }
        
        Task {
            do {
                let tags = try await GlimmerAIContextDispatcher.shared.extractImageLabels(from: image)
                let aiQuestion = await GlimmerAIContextDispatcher.shared.generateMuseumQuestion(image: image, tags: tags, historyMood: historicalMood)
                
                await MainActor.run {
                    withAnimation {
                        self.dynamicPromptQuestion = aiQuestion
                        self.isLoadingQuestion = false
                    }
                }
            } catch {
                await MainActor.run {
                    self.dynamicPromptQuestion = "看著這張照片，讓你聯想到了什麼？"
                    self.isLoadingQuestion = false
                }
            }
        }
    }
    
    /// 💡 尋找與給定日期最接近的心情記錄
    private func findMoodClosest(to targetDate: Date) -> String? {
        guard !moods.isEmpty else { return nil }
        
        let closest = moods.min(by: { 
            abs($0.timestamp.timeIntervalSince(targetDate)) < abs($1.timestamp.timeIntervalSince(targetDate)) 
        })
        
        // 如果是在同一個 24 小時內，視為有效歷史心情
        if let record = closest, abs(record.timestamp.timeIntervalSince(targetDate)) < 86400 {
            return record.moodType
        }
        
        return nil
    }
    
    private func archiveMemory() {
        let feedback = UIImpactFeedbackGenerator(style: .heavy); feedback.impactOccurred()
        isSaving = true
        
        // 💡 獲取當前心情（如果有歷史心情就用歷史的）
        let creationDate = PhotoKitService.shared.fetchCreationDate(for: photoIdentifier) ?? .now
        let historicalMood = findMoodClosest(to: creationDate)
        
        Task {
            // 🚀 回傳到 Gemini 進行最終共鳴分析
            let insight = await GlimmerAIContextDispatcher.shared.generateReflectionInsight(
                reflection: reflectionText,
                mood: historicalMood
            )
            
            await MainActor.run {
                let petForm = (petStates.first?.petType) ?? "小水滴"
                let newAsset = MemoryAsset(
                    photoIdentifier: photoIdentifier,
                    reflectionText: reflectionText,
                    promptQuestion: dynamicPromptQuestion,
                    petFormAtTime: petForm,
                    aiInsight: insight
                )
                modelContext.insert(newAsset)
                try? modelContext.save()
                isSaving = false
                dismiss()
            }
        }
    }
}
