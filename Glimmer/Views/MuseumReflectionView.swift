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

/// 引導式內省卡片：恢復標準底部按鈕佈局與系統背景色
struct MuseumReflectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    let photoIdentifier: String
    let pickerItem: PhotosPickerItem?
    let promptQuestion: String
    
    @State private var reflectionText: String = ""
    @State private var uiImage: UIImage? = nil
    @State private var fallbackImageData: Data? = nil
    @State private var isSaving: Bool = false
    
    @FocusState private var isInputFocused: Bool
    
    var body: some View {
        ZStack {
            // 💡 採用與博物館一致的淡粉紫漸層背景
            LinearGradient(
                colors: [Color(red: 0.98, green: 0.96, blue: 1.0), Color(red: 1.0, green: 0.94, blue: 0.96)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ).ignoresSafeArea()
            
            // 💡 裝飾性柔光球
            GeometryReader { geometry in
                Circle()
                    .fill(Color.pink.opacity(0.06))
                    .frame(width: 280, height: 280)
                    .blur(radius: 60)
                    .offset(x: -100, y: 100)
            }
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                mainContentScroll
                saveButtonFooter // 💡 恢復底部固定按鈕
            }
        }
        .navigationTitle("喚醒回憶")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("完成") {
                    isInputFocused = false
                }
            }
        }
        .onTapGesture {
            isInputFocused = false
        }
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
            if let displayImage = getDisplayImage() {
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
                Image(systemName: "pencil.and.outline")
                    .foregroundColor(.accentColor)
                Text("回憶內省筆記")
                    .font(.headline)
            }
            
            Text(promptQuestion)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
            
            ZStack(alignment: .topLeading) {
                if reflectionText.isEmpty {
                    Text("在這裡寫下你對這張照片的想法或感謝...")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .padding(.top, 20)
                        .padding(.leading, 16)
                        .allowsHitTesting(false)
                }
                
                TextEditor(text: $reflectionText)
                    .font(.body)
                    .focused($isInputFocused)
                    .frame(minHeight: 180)
                    .padding(12)
                    .background(Color(uiColor: .secondarySystemGroupedBackground))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color(uiColor: .separator).opacity(0.5), lineWidth: 0.5)
                    )
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(.white.opacity(0.7))
                .background(.ultraThinMaterial)
        )
        .cornerRadius(24)
        .padding(.horizontal, 20)
        .shadow(color: .black.opacity(0.05), radius: 10, y: 5)
    }
    
    private var saveButtonFooter: some View {
        VStack(spacing: 0) {
            Divider()
            Button {
                archiveMemory()
            } label: {
                HStack {
                    if isSaving {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: "archivebox.fill")
                        Text("將這段回憶存入博物館")
                            .fontWeight(.bold)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(reflectionText.isEmpty ? Color.gray.opacity(0.3) : Color.accentColor)
                .foregroundColor(.white)
                .cornerRadius(12)
                .shadow(color: reflectionText.isEmpty ? .clear : Color.accentColor.opacity(0.2), radius: 5, y: 3)
            }
            .disabled(reflectionText.isEmpty || isSaving)
            .padding(20)
            .background(Color(uiColor: .systemBackground))
        }
    }
    
    // MARK: - Helper Functions
    
    private func getDisplayImage() -> UIImage? {
        if let uiImage = uiImage { return uiImage }
        if let data = fallbackImageData, let image = UIImage(data: data) { return image }
        return nil
    }
    
    private func loadMainImage() async {
        uiImage = await PhotoKitService.shared.loadImage(by: photoIdentifier)
        if uiImage == nil, let pickerItem = pickerItem {
            if let data = try? await pickerItem.loadTransferable(type: Data.self) {
                self.fallbackImageData = data
            }
        }
    }
    
    private func archiveMemory() {
        let feedback = UIImpactFeedbackGenerator(style: .heavy); feedback.impactOccurred()
        isSaving = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            let newAsset = MemoryAsset(photoIdentifier: photoIdentifier, reflectionText: reflectionText, promptQuestion: promptQuestion, petFormAtTime: "小星火")
            modelContext.insert(newAsset)
            try? modelContext.save()
            dismiss()
        }
    }
}
