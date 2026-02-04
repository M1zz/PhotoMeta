//
//  MetadataView.swift
//  PhotoMeta
//
//  메타데이터 상세 뷰
//

import SwiftUI

struct MetadataView: View {
    let metadata: PhotoMetadata
    @State private var selectedCategory: MetadataCategory = .basic
    @State private var showingRawData = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // 카테고리 선택
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(MetadataCategory.allCases, id: \.self) { category in
                            CategoryChip(
                                category: category,
                                isSelected: selectedCategory == category,
                                hasData: hasData(for: category)
                            ) {
                                selectedCategory = category
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                
                // 선택된 카테고리 데이터
                VStack(alignment: .leading, spacing: 12) {
                    categoryContent
                }
                .padding()
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal)
                
                // Raw 데이터 보기
                Button {
                    showingRawData = true
                } label: {
                    HStack {
                        Image(systemName: "doc.text.magnifyingglass")
                        Text("원본 메타데이터 보기")
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
                .padding()
            }
        }
        .sheet(isPresented: $showingRawData) {
            RawMetadataView(properties: metadata.rawProperties ?? [:])
        }
    }
    
    @ViewBuilder
    private var categoryContent: some View {
        switch selectedCategory {
        case .basic:
            basicInfo
        case .camera:
            cameraInfo
        case .exposure:
            exposureInfo
        case .location:
            locationInfo
        case .copyright:
            copyrightInfo
        case .other:
            otherInfo
        }
    }
    
    private var basicInfo: some View {
        VStack(spacing: 0) {
            InfoRow(label: "파일 크기", value: metadata.formattedFileSize)
            Divider()
            InfoRow(label: "해상도", value: metadata.resolution)
            if let colorModel = metadata.colorModel {
                Divider()
                InfoRow(label: "색상 모델", value: colorModel)
            }
            if let dpi = metadata.dpiWidth {
                Divider()
                InfoRow(label: "DPI", value: "\(dpi)")
            }
        }
    }
    
    private var cameraInfo: some View {
        VStack(spacing: 0) {
            if let exif = metadata.exif {
                InfoRow(label: "카메라", value: exif.camera)
                if let lens = exif.lensModel {
                    Divider()
                    InfoRow(label: "렌즈", value: lens)
                }
                if let software = exif.software {
                    Divider()
                    InfoRow(label: "소프트웨어", value: software)
                }
            } else {
                Text("카메라 정보 없음")
                    .foregroundStyle(.secondary)
                    .padding()
            }
        }
    }
    
    private var exposureInfo: some View {
        VStack(spacing: 0) {
            if let exif = metadata.exif {
                if let exposure = exif.formattedExposure {
                    InfoRow(label: "셔터 속도", value: exposure)
                    Divider()
                }
                if let aperture = exif.formattedAperture {
                    InfoRow(label: "조리개", value: aperture)
                    Divider()
                }
                if let iso = exif.formattedISO {
                    InfoRow(label: "ISO", value: iso)
                    Divider()
                }
                if let focal = exif.formattedFocalLength {
                    InfoRow(label: "초점 거리", value: focal)
                    Divider()
                }
                if let flash = exif.flashDescription {
                    InfoRow(label: "플래시", value: flash)
                }
            } else {
                Text("노출 정보 없음")
                    .foregroundStyle(.secondary)
                    .padding()
            }
        }
    }
    
    private var locationInfo: some View {
        VStack(spacing: 0) {
            if let gps = metadata.gps {
                InfoRow(label: "위도", value: String(format: "%.6f", gps.latitude))
                Divider()
                InfoRow(label: "경도", value: String(format: "%.6f", gps.longitude))
                if let altitude = gps.formattedAltitude {
                    Divider()
                    InfoRow(label: "고도", value: altitude)
                }
                
                // 경고 메시지
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text("위치 정보가 포함되어 있습니다")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.orange.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .padding(.top)
            } else {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("위치 정보 없음")
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
        }
    }
    
    private var copyrightInfo: some View {
        VStack(spacing: 0) {
            if let tiff = metadata.tiff {
                if let copyright = tiff.copyright {
                    InfoRow(label: "저작권", value: copyright)
                    Divider()
                }
                if let artist = tiff.artist {
                    InfoRow(label: "작가", value: artist)
                }
            }
            
            if metadata.tiff?.copyright == nil && metadata.tiff?.artist == nil {
                Text("저작권 정보 없음")
                    .foregroundStyle(.secondary)
                    .padding()
            }
        }
    }
    
    private var otherInfo: some View {
        VStack(spacing: 0) {
            if let tiff = metadata.tiff, let orientation = tiff.orientationDescription {
                InfoRow(label: "방향", value: orientation)
            }
            
            if let exif = metadata.exif, let date = exif.formattedDate {
                Divider()
                InfoRow(label: "촬영일", value: date)
            }
        }
    }
    
    private func hasData(for category: MetadataCategory) -> Bool {
        switch category {
        case .basic:
            return true
        case .camera:
            return metadata.exif?.make != nil || metadata.exif?.model != nil
        case .exposure:
            return metadata.exif?.exposureTime != nil || metadata.exif?.fNumber != nil
        case .location:
            return metadata.hasLocation
        case .copyright:
            return metadata.tiff?.copyright != nil || metadata.tiff?.artist != nil
        case .other:
            return true
        }
    }
}

// MARK: - Category Chip
struct CategoryChip: View {
    let category: MetadataCategory
    let isSelected: Bool
    let hasData: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: category.icon)
                Text(category.rawValue)
                
                if category == .location && hasData {
                    Circle()
                        .fill(Color.orange)
                        .frame(width: 6, height: 6)
                }
            }
            .font(.subheadline)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(isSelected ? Color.blue : Color(.systemGray6))
            .foregroundStyle(isSelected ? .white : (hasData ? .primary : .secondary))
            .clipShape(Capsule())
        }
    }
}

// MARK: - Info Row
struct InfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
    }
}

// MARK: - Raw Metadata View
struct RawMetadataView: View {
    @Environment(\.dismiss) private var dismiss
    let properties: [String: Any]
    
    @State private var searchText = ""
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(sortedKeys, id: \.self) { key in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(key)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        if let dict = properties[key] as? [String: Any] {
                            ForEach(Array(dict.keys.sorted()), id: \.self) { subKey in
                                HStack {
                                    Text(subKey)
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                    Spacer()
                                    Text("\(String(describing: dict[subKey] ?? ""))")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                .padding(.leading)
                            }
                        } else {
                            Text("\(String(describing: properties[key] ?? ""))")
                                .font(.subheadline)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .searchable(text: $searchText, prompt: "검색")
            .navigationTitle("원본 메타데이터")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("닫기") { dismiss() }
                }
            }
        }
    }
    
    private var sortedKeys: [String] {
        let keys = Array(properties.keys).sorted()
        if searchText.isEmpty {
            return keys
        }
        return keys.filter { $0.localizedCaseInsensitiveContains(searchText) }
    }
}

#Preview {
    MetadataView(metadata: PhotoMetadata())
}
