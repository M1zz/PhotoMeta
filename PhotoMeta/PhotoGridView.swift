//
//  PhotoGridView.swift
//  PhotoMeta
//
//  사진 라이브러리 그리드 뷰
//

import SwiftUI
import Photos

struct PhotoGridView: View {
    @EnvironmentObject var photoManager: PhotoManager
    @State private var selectedAsset: PHAsset?
    @State private var showingAlbumPicker = false
    @State private var isSelectionMode = false
    
    let columns = [
        GridItem(.adaptive(minimum: 100), spacing: 2)
    ]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                if photoManager.isLoading {
                    ProgressView("사진 로드 중...")
                        .padding(.top, 100)
                } else if photoManager.photos.isEmpty {
                    emptyState
                } else {
                    LazyVGrid(columns: columns, spacing: 2) {
                        ForEach(photoManager.photos, id: \.localIdentifier) { asset in
                            PhotoThumbnail(
                                asset: asset,
                                isSelected: photoManager.selectedPhotos.contains(asset.localIdentifier),
                                isSelectionMode: isSelectionMode
                            )
                            .onTapGesture {
                                if isSelectionMode {
                                    photoManager.toggleSelection(asset)
                                } else {
                                    selectedAsset = asset
                                }
                            }
                            .onLongPressGesture {
                                isSelectionMode = true
                                photoManager.toggleSelection(asset)
                            }
                        }
                    }
                }
            }
            .navigationTitle(photoManager.currentAlbum?.localizedTitle ?? "모든 사진")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showingAlbumPicker = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "rectangle.stack")
                            Text("앨범")
                        }
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    if isSelectionMode {
                        HStack {
                            Button("전체") {
                                photoManager.selectAll()
                            }
                            
                            Button("완료") {
                                isSelectionMode = false
                                photoManager.deselectAll()
                            }
                        }
                    } else {
                        Button("선택") {
                            isSelectionMode = true
                        }
                    }
                }
            }
            .sheet(item: $selectedAsset) { asset in
                PhotoDetailView(asset: asset)
            }
            .sheet(isPresented: $showingAlbumPicker) {
                AlbumPickerView()
            }
            .overlay(alignment: .bottom) {
                if isSelectionMode && !photoManager.selectedPhotos.isEmpty {
                    selectionToolbar
                }
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 60))
                .foregroundStyle(.tertiary)
            
            Text("사진이 없습니다")
                .font(.title3)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 100)
    }
    
    private var selectionToolbar: some View {
        VStack(spacing: 0) {
            Divider()
            
            HStack {
                Text("\(photoManager.selectedPhotos.count)개 선택됨")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                NavigationLink {
                    BatchProcessView(preselectedAssets: photoManager.getSelectedAssets())
                } label: {
                    Label("일괄 처리", systemImage: "wand.and.stars")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .background(.ultraThinMaterial)
    }
}

// MARK: - Photo Thumbnail
struct PhotoThumbnail: View {
    let asset: PHAsset
    let isSelected: Bool
    let isSelectionMode: Bool
    
    @EnvironmentObject var photoManager: PhotoManager
    @State private var thumbnail: UIImage?
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topTrailing) {
                if let thumbnail = thumbnail {
                    Image(uiImage: thumbnail)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: geometry.size.width, height: geometry.size.width)
                        .clipped()
                } else {
                    Rectangle()
                        .fill(Color(.systemGray5))
                }
                
                // 위치 정보 표시
                if asset.location != nil {
                    Image(systemName: "location.fill")
                        .font(.caption2)
                        .foregroundStyle(.white)
                        .padding(4)
                        .background(Color.orange.opacity(0.8))
                        .clipShape(Circle())
                        .padding(4)
                }
                
                // 선택 표시
                if isSelectionMode {
                    ZStack {
                        Circle()
                            .fill(isSelected ? Color.blue : Color.white.opacity(0.8))
                            .frame(width: 24, height: 24)
                        
                        if isSelected {
                            Image(systemName: "checkmark")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                        }
                    }
                    .padding(6)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .task {
            let size = CGSize(width: 200, height: 200)
            thumbnail = await photoManager.getThumbnail(for: asset, size: size)
        }
    }
}

// MARK: - Album Picker View
struct AlbumPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var photoManager: PhotoManager
    
    var body: some View {
        NavigationStack {
            List {
                // 모든 사진
                Button {
                    Task {
                        await photoManager.loadPhotos()
                    }
                    dismiss()
                } label: {
                    HStack {
                        Image(systemName: "photo.on.rectangle")
                            .foregroundStyle(.blue)
                            .frame(width: 30)
                        
                        Text("모든 사진")
                        
                        Spacer()
                        
                        Text("\(photoManager.photos.count)")
                            .foregroundStyle(.secondary)
                        
                        if photoManager.currentAlbum == nil {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.blue)
                        }
                    }
                }
                .foregroundStyle(.primary)
                
                // 앨범 목록
                ForEach(photoManager.albums, id: \.localIdentifier) { album in
                    Button {
                        Task {
                            await photoManager.loadPhotos(from: album)
                        }
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: albumIcon(for: album))
                                .foregroundStyle(.blue)
                                .frame(width: 30)
                            
                            Text(album.localizedTitle ?? "알 수 없음")
                            
                            Spacer()
                            
                            Text("\(PHAsset.fetchAssets(in: album, options: nil).count)")
                                .foregroundStyle(.secondary)
                            
                            if photoManager.currentAlbum?.localIdentifier == album.localIdentifier {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.blue)
                            }
                        }
                    }
                    .foregroundStyle(.primary)
                }
            }
            .navigationTitle("앨범 선택")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("닫기") { dismiss() }
                }
            }
        }
    }
    
    private func albumIcon(for album: PHAssetCollection) -> String {
        switch album.assetCollectionSubtype {
        case .smartAlbumFavorites: return "heart.fill"
        case .smartAlbumScreenshots: return "camera.viewfinder"
        case .smartAlbumSelfPortraits: return "person.crop.square"
        case .smartAlbumPanoramas: return "pano"
        case .smartAlbumVideos: return "video"
        case .smartAlbumRecentlyAdded: return "clock"
        default: return "folder"
        }
    }
}

// MARK: - PHAsset Identifiable
extension PHAsset: @retroactive Identifiable {
    public var id: String { localIdentifier }
}

#Preview {
    PhotoGridView()
        .environmentObject(PhotoManager())
}
