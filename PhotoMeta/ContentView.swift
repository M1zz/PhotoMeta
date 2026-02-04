//
//  ContentView.swift
//  PhotoMeta
//
//  메인 탭 뷰
//

import SwiftUI
import Photos

struct ContentView: View {
    @EnvironmentObject var photoManager: PhotoManager
    @State private var selectedTab = 0
    
    var body: some View {
        Group {
            if photoManager.authorizationStatus == .authorized || 
               photoManager.authorizationStatus == .limited {
                mainTabView
            } else {
                PermissionView()
            }
        }
        .task {
            await photoManager.requestAuthorization()
        }
    }
    
    private var mainTabView: some View {
        TabView(selection: $selectedTab) {
            PhotoGridView()
                .tabItem {
                    Label("사진", systemImage: "photo.on.rectangle")
                }
                .tag(0)
            
            BatchProcessView()
                .tabItem {
                    Label("일괄 처리", systemImage: "square.stack.3d.up")
                }
                .tag(1)
            
            SettingsView()
                .tabItem {
                    Label("설정", systemImage: "gearshape")
                }
                .tag(2)
        }
    }
}

// MARK: - Permission View
struct PermissionView: View {
    @EnvironmentObject var photoManager: PhotoManager
    
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            
            Image(systemName: "photo.badge.exclamationmark")
                .font(.system(size: 80))
                .foregroundStyle(.orange)
            
            VStack(spacing: 12) {
                Text("사진 접근 권한 필요")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("사진의 메타데이터를 확인하고 편집하려면\n사진 라이브러리 접근 권한이 필요합니다.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            VStack(spacing: 16) {
                // 기능 설명
                VStack(alignment: .leading, spacing: 12) {
                    FeatureRow(icon: "location.slash", title: "위치 정보 제거", description: "GPS 좌표 완전 삭제")
                    FeatureRow(icon: "calendar.badge.clock", title: "촬영일 수정", description: "날짜/시간 변경")
                    FeatureRow(icon: "doc.badge.gearshape", title: "EXIF 편집", description: "카메라 정보, 저작권 등")
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal)
            
            Spacer()
            
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Text("설정에서 권한 허용")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .padding(.horizontal)
            .padding(.bottom, 32)
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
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
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(PhotoManager())
}
