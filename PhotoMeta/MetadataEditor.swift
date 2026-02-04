//
//  MetadataEditor.swift
//  PhotoMeta
//
//  메타데이터 편집 화면
//

import SwiftUI
import Photos
import MapKit

struct MetadataEditor: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var photoManager: PhotoManager
    
    let asset: PHAsset
    let metadata: PhotoMetadata
    
    // 편집 가능한 필드들
    @State private var removeLocation = false
    @State private var modifyDate = false
    @State private var newDate: Date
    @State private var addCopyright = false
    @State private var copyrightText = ""
    @State private var artistName = ""
    @State private var removeCameraInfo = false
    @State private var modifyLocation = false
    @State private var newLatitude = ""
    @State private var newLongitude = ""
    
    @State private var isProcessing = false
    @State private var showingSuccess = false
    @State private var errorMessage: String?
    
    init(asset: PHAsset, metadata: PhotoMetadata) {
        self.asset = asset
        self.metadata = metadata
        
        // 기존 값으로 초기화
        _newDate = State(initialValue: metadata.exif?.originalDate ?? Date())
        _copyrightText = State(initialValue: metadata.tiff?.copyright ?? "")
        _artistName = State(initialValue: metadata.tiff?.artist ?? "")
        
        if let gps = metadata.gps {
            _newLatitude = State(initialValue: String(format: "%.6f", gps.latitude))
            _newLongitude = State(initialValue: String(format: "%.6f", gps.longitude))
        }
    }
    
    var body: some View {
        NavigationStack {
            Form {
                // 위치 정보
                Section {
                    if metadata.hasLocation {
                        Toggle("위치 정보 제거", isOn: $removeLocation)
                        
                        if !removeLocation {
                            Toggle("위치 수정", isOn: $modifyLocation)
                            
                            if modifyLocation {
                                TextField("위도", text: $newLatitude)
                                    .keyboardType(.decimalPad)
                                TextField("경도", text: $newLongitude)
                                    .keyboardType(.decimalPad)
                            }
                        }
                    } else {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                            Text("위치 정보 없음")
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Label("위치", systemImage: "location")
                } footer: {
                    if metadata.hasLocation {
                        Text("SNS 업로드 전 위치 정보를 제거하면 프라이버시를 보호할 수 있습니다.")
                    }
                }
                
                // 날짜
                Section {
                    Toggle("촬영일 변경", isOn: $modifyDate)
                    
                    if modifyDate {
                        DatePicker("새 날짜", selection: $newDate)
                    }
                } header: {
                    Label("날짜", systemImage: "calendar")
                } footer: {
                    if let date = metadata.exif?.formattedDate {
                        Text("현재: \(date)")
                    }
                }
                
                // 저작권
                Section {
                    Toggle("저작권 정보 추가/수정", isOn: $addCopyright)
                    
                    if addCopyright {
                        TextField("저작권 (예: © 2025 홍길동)", text: $copyrightText)
                        TextField("작가 이름", text: $artistName)
                    }
                } header: {
                    Label("저작권", systemImage: "c.circle")
                }
                
                // 카메라 정보
                Section {
                    Toggle("카메라/렌즈 정보 제거", isOn: $removeCameraInfo)
                } header: {
                    Label("카메라", systemImage: "camera")
                } footer: {
                    if let exif = metadata.exif {
                        Text("현재: \(exif.camera)")
                    }
                }
                
                // 적용 버튼
                Section {
                    Button {
                        applyChanges()
                    } label: {
                        HStack {
                            Spacer()
                            if isProcessing {
                                ProgressView()
                                    .padding(.trailing, 8)
                                Text("처리 중...")
                            } else {
                                Image(systemName: "checkmark.circle.fill")
                                    .padding(.trailing, 4)
                                Text("변경사항 적용")
                            }
                            Spacer()
                        }
                        .font(.headline)
                    }
                    .disabled(!hasChanges || isProcessing)
                }
            }
            .navigationTitle("메타데이터 편집")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("취소") { dismiss() }
                }
            }
            .alert("완료", isPresented: $showingSuccess) {
                Button("확인") { dismiss() }
            } message: {
                Text("변경사항이 적용되었습니다.\n새 사진으로 저장되었습니다.")
            }
            .alert("오류", isPresented: .constant(errorMessage != nil)) {
                Button("확인") { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }
    
    private var hasChanges: Bool {
        removeLocation || modifyDate || addCopyright || removeCameraInfo || modifyLocation
    }
    
    private func applyChanges() {
        isProcessing = true
        
        Task {
            guard let imageData = await photoManager.getImageData(for: asset) else {
                errorMessage = "이미지를 불러올 수 없습니다"
                isProcessing = false
                return
            }
            
            var modifications = MetadataModifications()
            modifications.removeLocation = removeLocation
            modifications.removeCameraInfo = removeCameraInfo
            
            if modifyDate {
                modifications.newDate = newDate
            }
            
            if addCopyright && !copyrightText.isEmpty {
                modifications.copyright = copyrightText
                modifications.artist = artistName.isEmpty ? nil : artistName
            }
            
            if modifyLocation,
               let lat = Double(newLatitude),
               let lon = Double(newLongitude) {
                modifications.newLocation = CLLocationCoordinate2D(latitude: lat, longitude: lon)
            }
            
            // 메타데이터 수정
            var modifiedData = imageData
            
            if removeLocation {
                modifiedData = MetadataManager.removeLocationMetadata(from: modifiedData) ?? modifiedData
            } else if modifyLocation,
                      let lat = Double(newLatitude),
                      let lon = Double(newLongitude) {
                modifiedData = MetadataManager.modifyLocation(in: modifiedData, latitude: lat, longitude: lon) ?? modifiedData
            }
            
            if modifyDate {
                modifiedData = MetadataManager.modifyDate(in: modifiedData, newDate: newDate) ?? modifiedData
            }
            
            if addCopyright && !copyrightText.isEmpty {
                modifiedData = MetadataManager.addCopyright(
                    to: modifiedData,
                    copyright: copyrightText,
                    artist: artistName.isEmpty ? nil : artistName
                ) ?? modifiedData
            }
            
            if removeCameraInfo {
                let cameraModifications = MetadataModifications(removeCameraInfo: true)
                modifiedData = MetadataManager.modifyMetadata(in: modifiedData, modifications: cameraModifications) ?? modifiedData
            }
            
            // 저장
            do {
                try await photoManager.saveModifiedImage(
                    originalAsset: asset,
                    newImageData: modifiedData,
                    newMetadata: nil
                )
                showingSuccess = true
            } catch {
                errorMessage = error.localizedDescription
            }
            
            isProcessing = false
        }
    }
}

#Preview {
    MetadataEditor(asset: PHAsset(), metadata: PhotoMetadata())
        .environmentObject(PhotoManager())
}
