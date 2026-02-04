//
//  BatchProcessView.swift
//  PhotoMeta
//
//  여러 사진 일괄 처리
//

import SwiftUI
import Photos

struct BatchProcessView: View {
    @EnvironmentObject var photoManager: PhotoManager
    
    var preselectedAssets: [PHAsset]?
    
    @State private var selectedAssets: [PHAsset] = []
    @State private var showingPhotoPicker = false
    @State private var selectedAction: QuickAction = .removeLocation
    @State private var isProcessing = false
    @State private var processingResults: [ProcessingResult] = []
    @State private var showingResults = false
    
    // 날짜 수정용
    @State private var newDate = Date()
    @State private var dateOffset: Int = 0 // 시간 오프셋 (시간)
    
    // 저작권 추가용
    @State private var copyrightText = ""
    @State private var artistName = ""
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // 선택된 사진들
                    selectedPhotosSection
                    
                    // 작업 선택
                    if !selectedAssets.isEmpty {
                        actionSelectionSection
                        
                        // 작업별 설정
                        actionOptionsSection
                        
                        // 실행 버튼
                        executeButton
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("일괄 처리")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingPhotoPicker = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingPhotoPicker) {
                BatchPhotoPickerView(selectedAssets: $selectedAssets)
            }
            .sheet(isPresented: $showingResults) {
                BatchResultsView(results: processingResults)
            }
            .onAppear {
                if let preselected = preselectedAssets {
                    selectedAssets = preselected
                }
            }
        }
    }
    
    // MARK: - Selected Photos Section
    private var selectedPhotosSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("선택된 사진")
                    .font(.headline)
                
                Spacer()
                
                if !selectedAssets.isEmpty {
                    Button("전체 해제") {
                        selectedAssets.removeAll()
                    }
                    .font(.subheadline)
                    .foregroundStyle(.red)
                }
            }
            
            if selectedAssets.isEmpty {
                // 빈 상태
                VStack(spacing: 16) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 50))
                        .foregroundStyle(.tertiary)
                    
                    Text("처리할 사진을 선택하세요")
                        .foregroundStyle(.secondary)
                    
                    Button {
                        showingPhotoPicker = true
                    } label: {
                        Label("사진 선택", systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                // 선택된 사진 그리드
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(selectedAssets, id: \.localIdentifier) { asset in
                            BatchThumbnail(asset: asset) {
                                selectedAssets.removeAll { $0.localIdentifier == asset.localIdentifier }
                            }
                        }
                        
                        // 추가 버튼
                        Button {
                            showingPhotoPicker = true
                        } label: {
                            VStack {
                                Image(systemName: "plus")
                                    .font(.title2)
                            }
                            .frame(width: 80, height: 80)
                            .background(Color(.systemGray5))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }
                
                Text("\(selectedAssets.count)개 선택됨")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    // MARK: - Action Selection
    private var actionSelectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("작업 선택")
                .font(.headline)
            
            ForEach(QuickAction.allCases) { action in
                Button {
                    selectedAction = action
                } label: {
                    HStack {
                        Image(systemName: action.icon)
                            .font(.title3)
                            .foregroundStyle(action.color)
                            .frame(width: 32)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(action.rawValue)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundStyle(.primary)
                            Text(action.description)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        Spacer()
                        
                        if selectedAction == action {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.blue)
                        }
                    }
                    .padding()
                    .background(selectedAction == action ? action.color.opacity(0.1) : Color(.tertiarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    // MARK: - Action Options
    @ViewBuilder
    private var actionOptionsSection: some View {
        switch selectedAction {
        case .modifyDate:
            VStack(alignment: .leading, spacing: 12) {
                Text("날짜 설정")
                    .font(.headline)
                
                Picker("모드", selection: $dateOffset) {
                    Text("특정 날짜로").tag(0)
                    Text("시간 조정").tag(1)
                }
                .pickerStyle(.segmented)
                
                if dateOffset == 0 {
                    DatePicker("새 날짜", selection: $newDate)
                } else {
                    Stepper("시간 조정: \(dateOffset > 0 ? "+" : "")\(dateOffset)시간", value: $dateOffset, in: -24...24)
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            
        case .addCopyright:
            VStack(alignment: .leading, spacing: 12) {
                Text("저작권 정보")
                    .font(.headline)
                
                TextField("저작권 (예: © 2025 홍길동)", text: $copyrightText)
                    .textFieldStyle(.roundedBorder)
                
                TextField("작가 이름", text: $artistName)
                    .textFieldStyle(.roundedBorder)
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            
        default:
            EmptyView()
        }
    }
    
    // MARK: - Execute Button
    private var executeButton: some View {
        Button {
            executeProcessing()
        } label: {
            HStack {
                if isProcessing {
                    ProgressView()
                        .tint(.white)
                        .padding(.trailing, 8)
                    Text("처리 중... (\(processingResults.filter { $0.status == .success }.count)/\(selectedAssets.count))")
                } else {
                    Image(systemName: "play.fill")
                    Text("\(selectedAssets.count)개 사진 처리")
                }
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding()
            .background(isProcessing ? Color.gray : selectedAction.color)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .disabled(isProcessing || !isValidInput)
    }
    
    private var isValidInput: Bool {
        switch selectedAction {
        case .addCopyright:
            return !copyrightText.isEmpty
        default:
            return true
        }
    }
    
    // MARK: - Execute Processing
    private func executeProcessing() {
        isProcessing = true
        processingResults = selectedAssets.map { asset in
            ProcessingResult(
                assetId: asset.localIdentifier,
                fileName: asset.fileName,
                status: .pending
            )
        }
        
        Task {
            for (index, asset) in selectedAssets.enumerated() {
                // 상태 업데이트: 처리 중
                await MainActor.run {
                    processingResults[index].status = .processing
                }
                
                do {
                    guard let imageData = await photoManager.getImageData(for: asset) else {
                        throw NSError(domain: "PhotoMeta", code: 1, userInfo: [NSLocalizedDescriptionKey: "이미지를 불러올 수 없습니다"])
                    }
                    
                    var modifiedData: Data?
                    
                    switch selectedAction {
                    case .removeLocation:
                        modifiedData = MetadataManager.removeLocationMetadata(from: imageData)
                        
                    case .removeAllMetadata:
                        modifiedData = MetadataManager.removeAllMetadata(from: imageData)
                        
                    case .modifyDate:
                        if dateOffset == 0 {
                            modifiedData = MetadataManager.modifyDate(in: imageData, newDate: newDate)
                        } else {
                            // 기존 날짜에서 오프셋 적용
                            let metadata = MetadataManager.readMetadata(from: imageData)
                            let originalDate = metadata?.exif?.originalDate ?? Date()
                            let adjustedDate = Calendar.current.date(byAdding: .hour, value: dateOffset, to: originalDate) ?? originalDate
                            modifiedData = MetadataManager.modifyDate(in: imageData, newDate: adjustedDate)
                        }
                        
                    case .addCopyright:
                        modifiedData = MetadataManager.addCopyright(
                            to: imageData,
                            copyright: copyrightText,
                            artist: artistName.isEmpty ? nil : artistName
                        )
                        
                    case .removeCameraInfo:
                        let modifications = MetadataModifications(removeCameraInfo: true)
                        modifiedData = MetadataManager.modifyMetadata(in: imageData, modifications: modifications)
                    }
                    
                    guard let data = modifiedData else {
                        throw NSError(domain: "PhotoMeta", code: 2, userInfo: [NSLocalizedDescriptionKey: "이미지 처리 실패"])
                    }
                    
                    try await photoManager.saveModifiedImage(
                        originalAsset: asset,
                        newImageData: data,
                        newMetadata: nil
                    )
                    
                    await MainActor.run {
                        processingResults[index].status = .success
                    }
                    
                } catch {
                    await MainActor.run {
                        processingResults[index].status = .failed
                        processingResults[index].message = error.localizedDescription
                    }
                }
            }
            
            await MainActor.run {
                isProcessing = false
                showingResults = true
            }
        }
    }
}

// MARK: - Batch Thumbnail
struct BatchThumbnail: View {
    let asset: PHAsset
    let onRemove: () -> Void
    
    @EnvironmentObject var photoManager: PhotoManager
    @State private var thumbnail: UIImage?
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            if let thumbnail = thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 80, height: 80)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(.systemGray5))
                    .frame(width: 80, height: 80)
                    .overlay(ProgressView())
            }
            
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.white, .red)
            }
            .offset(x: 6, y: -6)
        }
        .task {
            thumbnail = await photoManager.getThumbnail(for: asset, size: CGSize(width: 160, height: 160))
        }
    }
}

// MARK: - Batch Photo Picker
struct BatchPhotoPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var photoManager: PhotoManager
    @Binding var selectedAssets: [PHAsset]
    
    @State private var tempSelection: Set<String> = []
    
    let columns = [GridItem(.adaptive(minimum: 80), spacing: 2)]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 2) {
                    ForEach(photoManager.photos, id: \.localIdentifier) { asset in
                        BatchPickerThumbnail(
                            asset: asset,
                            isSelected: tempSelection.contains(asset.localIdentifier)
                        )
                        .onTapGesture {
                            toggleSelection(asset)
                        }
                    }
                }
            }
            .navigationTitle("사진 선택")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("취소") { dismiss() }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("완료 (\(tempSelection.count))") {
                        applySelection()
                    }
                    .disabled(tempSelection.isEmpty)
                }
            }
            .onAppear {
                tempSelection = Set(selectedAssets.map { $0.localIdentifier })
            }
        }
    }
    
    private func toggleSelection(_ asset: PHAsset) {
        if tempSelection.contains(asset.localIdentifier) {
            tempSelection.remove(asset.localIdentifier)
        } else {
            tempSelection.insert(asset.localIdentifier)
        }
    }
    
    private func applySelection() {
        selectedAssets = photoManager.photos.filter { tempSelection.contains($0.localIdentifier) }
        dismiss()
    }
}

struct BatchPickerThumbnail: View {
    let asset: PHAsset
    let isSelected: Bool
    
    @EnvironmentObject var photoManager: PhotoManager
    @State private var thumbnail: UIImage?
    
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            if let thumbnail = thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 80, height: 80)
                    .clipped()
            } else {
                Rectangle()
                    .fill(Color(.systemGray5))
                    .frame(width: 80, height: 80)
            }
            
            if isSelected {
                ZStack {
                    Circle()
                        .fill(Color.blue)
                        .frame(width: 24, height: 24)
                    Image(systemName: "checkmark")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                }
                .padding(4)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 0)
                .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 3)
        )
        .task {
            thumbnail = await photoManager.getThumbnail(for: asset, size: CGSize(width: 160, height: 160))
        }
    }
}

// MARK: - Batch Results View
struct BatchResultsView: View {
    @Environment(\.dismiss) private var dismiss
    let results: [ProcessingResult]
    
    var successCount: Int {
        results.filter { $0.status == .success }.count
    }
    
    var failedCount: Int {
        results.filter { $0.status == .failed }.count
    }
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        VStack {
                            Text("\(successCount)")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundStyle(.green)
                            Text("성공")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        
                        Divider()
                        
                        VStack {
                            Text("\(failedCount)")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundStyle(failedCount > 0 ? .red : .secondary)
                            Text("실패")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.vertical)
                }
                
                Section("상세 결과") {
                    ForEach(results) { result in
                        HStack {
                            Image(systemName: result.status.icon)
                                .foregroundStyle(result.status.color)
                            
                            VStack(alignment: .leading) {
                                Text(result.fileName)
                                    .font(.subheadline)
                                
                                if let message = result.message {
                                    Text(message)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("처리 결과")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("완료") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    BatchProcessView()
        .environmentObject(PhotoManager())
}
