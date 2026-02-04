//
//  SettingsView.swift
//  PhotoMeta
//
//  앱 설정
//

import SwiftUI
import Photos

struct SettingsView: View {
    @AppStorage("autoRemoveLocation") private var autoRemoveLocation = false
    @AppStorage("showLocationWarning") private var showLocationWarning = true
    @AppStorage("defaultExportWithoutMetadata") private var defaultExportWithoutMetadata = true
    @AppStorage("hapticFeedback") private var hapticFeedback = true
    
    @State private var showingResetAlert = false
    @State private var photoLibraryStatus: PHAuthorizationStatus = .notDetermined
    
    var body: some View {
        NavigationStack {
            Form {
                // 프라이버시 설정
                Section {
                    Toggle(isOn: $showLocationWarning) {
                        Label("위치 정보 경고 표시", systemImage: "exclamationmark.triangle")
                    }
                    
                    Toggle(isOn: $defaultExportWithoutMetadata) {
                        Label("내보내기 시 위치 제거", systemImage: "location.slash")
                    }
                } header: {
                    Label("프라이버시", systemImage: "hand.raised")
                } footer: {
                    Text("위치 정보가 있는 사진을 볼 때 경고를 표시하고, 공유 시 자동으로 위치를 제거합니다.")
                }
                
                // 앱 동작
                Section {
                    Toggle(isOn: $hapticFeedback) {
                        Label("햅틱 피드백", systemImage: "hand.tap")
                    }
                } header: {
                    Label("앱 동작", systemImage: "gearshape")
                }
                
                // 권한 상태
                Section {
                    HStack {
                        Label("사진 라이브러리", systemImage: "photo.on.rectangle")
                        Spacer()
                        Text(permissionStatusText)
                            .foregroundStyle(permissionStatusColor)
                    }
                    
                    if photoLibraryStatus != .authorized {
                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            Label("설정에서 권한 변경", systemImage: "arrow.up.forward.app")
                        }
                    }
                } header: {
                    Label("권한", systemImage: "lock.shield")
                }
                
                // 앱 정보
                Section {
                    HStack {
                        Text("버전")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }
                    
                    NavigationLink {
                        AboutView()
                    } label: {
                        Label("앱 정보", systemImage: "info.circle")
                    }
                    
                    Link(destination: URL(string: "mailto:support@leeo.app")!) {
                        Label("문의하기", systemImage: "envelope")
                    }
                    
                    Link(destination: URL(string: "https://leeo.app/privacy")!) {
                        Label("개인정보 처리방침", systemImage: "hand.raised")
                    }
                } header: {
                    Label("정보", systemImage: "info.circle")
                }
                
                // 데이터
                Section {
                    Button(role: .destructive) {
                        showingResetAlert = true
                    } label: {
                        Label("설정 초기화", systemImage: "arrow.counterclockwise")
                    }
                } header: {
                    Label("데이터", systemImage: "cylinder.split.1x2")
                }
                
                // 기능 안내
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "star.fill")
                                .foregroundStyle(.yellow)
                            Text("Photo Meta 기능")
                                .font(.headline)
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            FeatureItem(icon: "checkmark.circle.fill", text: "EXIF 메타데이터 조회")
                            FeatureItem(icon: "checkmark.circle.fill", text: "위치 정보 제거")
                            FeatureItem(icon: "checkmark.circle.fill", text: "촬영일 수정")
                            FeatureItem(icon: "checkmark.circle.fill", text: "저작권 정보 추가")
                            FeatureItem(icon: "checkmark.circle.fill", text: "카메라 정보 제거")
                            FeatureItem(icon: "checkmark.circle.fill", text: "일괄 처리")
                        }
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 8)
                }
            }
            .navigationTitle("설정")
            .onAppear {
                photoLibraryStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
            }
            .alert("설정 초기화", isPresented: $showingResetAlert) {
                Button("취소", role: .cancel) {}
                Button("초기화", role: .destructive) {
                    resetSettings()
                }
            } message: {
                Text("모든 설정이 기본값으로 초기화됩니다.")
            }
        }
    }
    
    private var permissionStatusText: String {
        switch photoLibraryStatus {
        case .authorized: return "허용됨"
        case .limited: return "제한됨"
        case .denied: return "거부됨"
        case .restricted: return "제한됨"
        case .notDetermined: return "미결정"
        @unknown default: return "알 수 없음"
        }
    }
    
    private var permissionStatusColor: Color {
        switch photoLibraryStatus {
        case .authorized: return .green
        case .limited: return .orange
        default: return .red
        }
    }
    
    private func resetSettings() {
        autoRemoveLocation = false
        showLocationWarning = true
        defaultExportWithoutMetadata = true
        hapticFeedback = true
    }
}

// MARK: - Feature Item
struct FeatureItem: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(.green)
            Text(text)
        }
    }
}

// MARK: - About View
struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                // 앱 아이콘
                VStack(spacing: 16) {
                    Image(systemName: "photo.badge.checkmark")
                        .font(.system(size: 80))
                        .foregroundStyle(.blue)
                    
                    VStack(spacing: 4) {
                        Text("Photo Meta")
                            .font(.title)
                            .fontWeight(.bold)
                        
                        Text("버전 1.0.0")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.top, 32)
                
                // 설명
                VStack(alignment: .leading, spacing: 16) {
                    Text("Photo Meta는 사진의 메타데이터를 확인하고 편집할 수 있는 프라이버시 중심 앱입니다.")
                        .font(.body)
                    
                    Text("SNS에 사진을 올리기 전 위치 정보를 제거하여 개인정보를 보호하세요. 촬영일을 수정하고, 저작권 정보를 추가할 수도 있습니다.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal)
                
                // 주요 기능
                VStack(alignment: .leading, spacing: 12) {
                    Text("주요 기능")
                        .font(.headline)
                    
                    VStack(spacing: 8) {
                        AboutFeatureRow(icon: "location.slash.fill", title: "위치 정보 제거", description: "GPS 좌표 완전 삭제")
                        AboutFeatureRow(icon: "calendar.badge.clock", title: "촬영일 수정", description: "날짜/시간 변경, 시간대 보정")
                        AboutFeatureRow(icon: "c.circle.fill", title: "저작권 추가", description: "저작권 및 작가 정보 삽입")
                        AboutFeatureRow(icon: "camera.badge.ellipsis", title: "카메라 정보 제거", description: "기기/렌즈 정보 삭제")
                        AboutFeatureRow(icon: "square.stack.3d.up.fill", title: "일괄 처리", description: "여러 사진 한 번에 처리")
                        AboutFeatureRow(icon: "doc.text.magnifyingglass", title: "메타데이터 조회", description: "EXIF, TIFF, GPS, IPTC 상세 정보")
                    }
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal)
                
                // 프라이버시 안내
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "hand.raised.fill")
                            .foregroundStyle(.blue)
                        Text("프라이버시")
                            .font(.headline)
                    }
                    
                    Text("Photo Meta는 사진 데이터를 외부로 전송하지 않습니다. 모든 처리는 기기 내에서 이루어지며, 수정된 사진은 새 파일로 저장됩니다.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .background(Color.blue.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal)
                
                // 저작권
                Text("© 2025 Leeo Apps. All rights reserved.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .padding(.bottom, 32)
            }
        }
        .navigationTitle("정보")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AboutFeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.blue)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
    }
}

#Preview {
    SettingsView()
}
