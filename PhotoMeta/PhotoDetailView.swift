//
//  PhotoDetailView.swift
//  PhotoMeta
//
//  사진 상세 뷰 및 메타데이터 표시
//

import SwiftUI
import Photos
import MapKit

struct PhotoDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var photoManager: PhotoManager
    
    let asset: PHAsset
    
    @State private var image: UIImage?
    @State private var metadata: PhotoMetadata?
    @State private var isLoadingMetadata = true
    @State private var showingEditor = false
    @State private var showingQuickActions = false
    @State private var selectedAction: QuickAction?
    @State private var showingExportSheet = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // 사진 이미지
                    photoSection
                    
                    // 빠른 작업 버튼
                    quickActionsSection
                    
                    // 메타데이터 섹션들
                    if isLoadingMetadata {
                        ProgressView("메타데이터 로드 중...")
                            .padding()
                    } else if let metadata = metadata {
                        metadataSections(metadata)
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("사진 정보")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("닫기") { dismiss() }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            showingEditor = true
                        } label: {
                            Label("메타데이터 편집", systemImage: "pencil")
                        }
                        
                        Button {
                            showingExportSheet = true
                        } label: {
                            Label("내보내기", systemImage: "square.and.arrow.up")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(isPresented: $showingEditor) {
                if let metadata = metadata {
                    MetadataEditor(asset: asset, metadata: metadata)
                }
            }
            .sheet(item: $selectedAction) { action in
                QuickActionSheet(asset: asset, action: action, metadata: metadata)
            }
            .sheet(isPresented: $showingExportSheet) {
                ExportSheet(asset: asset, metadata: metadata)
            }
            .task {
                await loadData()
            }
        }
    }
    
    // MARK: - Photo Section
    private var photoSection: some View {
        VStack(spacing: 12) {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .black.opacity(0.1), radius: 5, y: 2)
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray5))
                    .frame(height: 200)
                    .overlay(ProgressView())
            }
            
            // 파일 정보
            HStack(spacing: 16) {
                Label(asset.fileName, systemImage: "doc")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Label(asset.formattedFileSize, systemImage: "internaldrive")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    // MARK: - Quick Actions
    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("빠른 작업")
                .font(.headline)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(QuickAction.allCases) { action in
                        QuickActionButton(action: action) {
                            selectedAction = action
                        }
                        .disabled(action == .removeLocation && metadata?.hasLocation != true)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    // MARK: - Metadata Sections
    @ViewBuilder
    private func metadataSections(_ metadata: PhotoMetadata) -> some View {
        // 기본 정보
        MetadataSection(title: "기본 정보", icon: "doc.text") {
            MetadataRow(label: "파일명", value: asset.fileName)
            MetadataRow(label: "크기", value: metadata.formattedFileSize)
            MetadataRow(label: "해상도", value: metadata.resolution)
            if let colorModel = metadata.colorModel {
                MetadataRow(label: "색상 모델", value: colorModel)
            }
            if let dpi = metadata.dpiWidth {
                MetadataRow(label: "DPI", value: "\(dpi)")
            }
        }
        
        // 카메라 정보
        if let exif = metadata.exif {
            MetadataSection(title: "카메라", icon: "camera") {
                MetadataRow(label: "카메라", value: exif.camera)
                if let lens = exif.lensModel {
                    MetadataRow(label: "렌즈", value: lens)
                }
                if let software = exif.software {
                    MetadataRow(label: "소프트웨어", value: software)
                }
            }
            
            // 노출 정보
            if exif.exposureTime != nil || exif.fNumber != nil || exif.isoSpeedRatings != nil {
                MetadataSection(title: "노출", icon: "sun.max") {
                    if let exposure = exif.formattedExposure {
                        MetadataRow(label: "셔터 속도", value: exposure)
                    }
                    if let aperture = exif.formattedAperture {
                        MetadataRow(label: "조리개", value: aperture)
                    }
                    if let iso = exif.formattedISO {
                        MetadataRow(label: "ISO", value: iso)
                    }
                    if let focal = exif.formattedFocalLength {
                        MetadataRow(label: "초점 거리", value: focal)
                    }
                    if let flash = exif.flashDescription {
                        MetadataRow(label: "플래시", value: flash)
                    }
                }
            }
            
            // 날짜 정보
            if let date = exif.formattedDate {
                MetadataSection(title: "날짜", icon: "calendar") {
                    MetadataRow(label: "촬영일", value: date)
                }
            }
        }
        
        // 위치 정보
        if let gps = metadata.gps {
            MetadataSection(title: "위치", icon: "location", isSensitive: true) {
                // 지도
                Map(initialPosition: .region(MKCoordinateRegion(
                    center: gps.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                ))) {
                    Marker("촬영 위치", coordinate: gps.coordinate)
                }
                .frame(height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                
                MetadataRow(label: "좌표", value: gps.formattedCoordinate)
                
                if let altitude = gps.formattedAltitude {
                    MetadataRow(label: "고도", value: altitude)
                }
            }
        }
        
        // 저작권 정보
        if let tiff = metadata.tiff, (tiff.copyright != nil || tiff.artist != nil) {
            MetadataSection(title: "저작권", icon: "c.circle") {
                if let copyright = tiff.copyright {
                    MetadataRow(label: "저작권", value: copyright)
                }
                if let artist = tiff.artist {
                    MetadataRow(label: "작가", value: artist)
                }
            }
        }
    }
    
    // MARK: - Load Data
    private func loadData() async {
        // 이미지 로드
        image = await photoManager.getFullImage(for: asset)
        
        // 메타데이터 로드
        if let data = await photoManager.getImageData(for: asset) {
            metadata = MetadataManager.readMetadata(from: data)
        }
        
        isLoadingMetadata = false
    }
}

// MARK: - Metadata Section
struct MetadataSection<Content: View>: View {
    let title: String
    let icon: String
    var isSensitive: Bool = false
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(isSensitive ? .orange : .blue)
                Text(title)
                    .font(.headline)
                
                if isSensitive {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
            
            VStack(spacing: 0) {
                content
            }
            .background(Color(.tertiarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Metadata Row
struct MetadataRow: View {
    let label: String
    let value: String
    var isSensitive: Bool = false
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            
            Spacer()
            
            Text(value)
                .foregroundStyle(isSensitive ? .orange : .primary)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}

// MARK: - Quick Action Button
struct QuickActionButton: View {
    let action: QuickAction
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                Image(systemName: action.icon)
                    .font(.title2)
                    .foregroundStyle(action.color)
                    .frame(width: 50, height: 50)
                    .background(action.color.opacity(0.1))
                    .clipShape(Circle())
                
                Text(action.rawValue)
                    .font(.caption)
                    .foregroundStyle(.primary)
            }
            .frame(width: 80)
        }
    }
}

// MARK: - Quick Action Sheet
struct QuickActionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var photoManager: PhotoManager
    
    let asset: PHAsset
    let action: QuickAction
    let metadata: PhotoMetadata?
    
    @State private var isProcessing = false
    @State private var showingSuccess = false
    @State private var errorMessage: String?
    
    // 날짜 수정용
    @State private var selectedDate = Date()
    
    // 저작권 추가용
    @State private var copyrightText = ""
    @State private var artistName = ""
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // 아이콘
                Image(systemName: action.icon)
                    .font(.system(size: 50))
                    .foregroundStyle(action.color)
                    .padding()
                    .background(action.color.opacity(0.1))
                    .clipShape(Circle())
                
                // 제목 및 설명
                VStack(spacing: 8) {
                    Text(action.rawValue)
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text(action.description)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                // 액션별 입력
                switch action {
                case .modifyDate:
                    DatePicker("새 날짜", selection: $selectedDate)
                        .datePickerStyle(.graphical)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    
                case .addCopyright:
                    VStack(spacing: 16) {
                        TextField("저작권 (예: © 2025 홍길동)", text: $copyrightText)
                            .textFieldStyle(.roundedBorder)
                        
                        TextField("작가 이름", text: $artistName)
                            .textFieldStyle(.roundedBorder)
                    }
                    .padding()
                    
                default:
                    // 경고 메시지
                    if action == .removeAllMetadata {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            Text("이 작업은 되돌릴 수 없습니다")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .background(Color.orange.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                
                Spacer()
                
                // 실행 버튼
                Button {
                    executeAction()
                } label: {
                    if isProcessing {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding()
                    } else {
                        Text("실행")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                }
                .background(action.color)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .disabled(isProcessing || !isValid)
            }
            .padding()
            .navigationTitle(action.rawValue)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("취소") { dismiss() }
                }
            }
            .alert("완료", isPresented: $showingSuccess) {
                Button("확인") { dismiss() }
            } message: {
                Text("사진이 성공적으로 처리되었습니다.\n새 사진으로 저장되었습니다.")
            }
            .alert("오류", isPresented: .constant(errorMessage != nil)) {
                Button("확인") { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }
    
    private var isValid: Bool {
        switch action {
        case .addCopyright:
            return !copyrightText.isEmpty
        default:
            return true
        }
    }
    
    private func executeAction() {
        isProcessing = true
        
        Task {
            guard let imageData = await photoManager.getImageData(for: asset) else {
                errorMessage = "이미지를 불러올 수 없습니다"
                isProcessing = false
                return
            }
            
            var modifiedData: Data?
            
            switch action {
            case .removeLocation:
                modifiedData = MetadataManager.removeLocationMetadata(from: imageData)
                
            case .removeAllMetadata:
                modifiedData = MetadataManager.removeAllMetadata(from: imageData)
                
            case .modifyDate:
                modifiedData = MetadataManager.modifyDate(in: imageData, newDate: selectedDate)
                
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
            
            if let data = modifiedData {
                do {
                    try await photoManager.saveModifiedImage(
                        originalAsset: asset,
                        newImageData: data,
                        newMetadata: nil
                    )
                    showingSuccess = true
                } catch {
                    errorMessage = error.localizedDescription
                }
            } else {
                errorMessage = "이미지 처리에 실패했습니다"
            }
            
            isProcessing = false
        }
    }
}

// MARK: - Export Sheet
struct ExportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var photoManager: PhotoManager
    
    let asset: PHAsset
    let metadata: PhotoMetadata?
    
    @State private var removeLocation = true
    @State private var removeAllMetadata = false
    @State private var isExporting = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("내보내기 옵션") {
                    Toggle("위치 정보 제거", isOn: $removeLocation)
                        .disabled(removeAllMetadata)
                    
                    Toggle("모든 메타데이터 제거", isOn: $removeAllMetadata)
                }
                
                Section {
                    Button {
                        exportPhoto()
                    } label: {
                        if isExporting {
                            HStack {
                                ProgressView()
                                Text("내보내는 중...")
                            }
                        } else {
                            Label("공유", systemImage: "square.and.arrow.up")
                        }
                    }
                    .disabled(isExporting)
                }
            }
            .navigationTitle("내보내기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("닫기") { dismiss() }
                }
            }
        }
    }
    
    private func exportPhoto() {
        isExporting = true
        
        Task {
            guard let imageData = await photoManager.getImageData(for: asset) else {
                isExporting = false
                return
            }
            
            var exportData = imageData
            
            if removeAllMetadata {
                exportData = MetadataManager.removeAllMetadata(from: imageData) ?? imageData
            } else if removeLocation {
                exportData = MetadataManager.removeLocationMetadata(from: imageData) ?? imageData
            }
            
            if let image = UIImage(data: exportData) {
                await MainActor.run {
                    let activityVC = UIActivityViewController(
                        activityItems: [image],
                        applicationActivities: nil
                    )
                    
                    if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                       let window = windowScene.windows.first,
                       let rootVC = window.rootViewController {
                        rootVC.present(activityVC, animated: true)
                    }
                    
                    isExporting = false
                }
            }
        }
    }
}

#Preview {
    Text("Preview")
}
