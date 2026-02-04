//
//  PhotoManager.swift
//  PhotoMeta
//
//  PhotoKit 기반 사진 관리
//

import SwiftUI
import Photos
import UIKit

@MainActor
class PhotoManager: ObservableObject {
    @Published var authorizationStatus: PHAuthorizationStatus = .notDetermined
    @Published var photos: [PHAsset] = []
    @Published var selectedPhotos: Set<String> = []
    @Published var isLoading = false
    @Published var albums: [PHAssetCollection] = []
    @Published var currentAlbum: PHAssetCollection?
    
    private let imageManager = PHCachingImageManager()
    
    init() {
        authorizationStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    }
    
    // MARK: - Authorization
    func requestAuthorization() async {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        authorizationStatus = status
        
        if status == .authorized || status == .limited {
            await loadPhotos()
            await loadAlbums()
        }
    }
    
    // MARK: - Load Photos
    func loadPhotos(from album: PHAssetCollection? = nil) async {
        isLoading = true
        currentAlbum = album
        
        let fetchOptions = PHFetchOptions()
        fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        fetchOptions.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
        
        let results: PHFetchResult<PHAsset>
        if let album = album {
            results = PHAsset.fetchAssets(in: album, options: fetchOptions)
        } else {
            results = PHAsset.fetchAssets(with: fetchOptions)
        }
        
        var assets: [PHAsset] = []
        results.enumerateObjects { asset, _, _ in
            assets.append(asset)
        }
        
        photos = assets
        isLoading = false
    }
    
    // MARK: - Load Albums
    func loadAlbums() async {
        var collections: [PHAssetCollection] = []
        
        // 스마트 앨범
        let smartAlbums = PHAssetCollection.fetchAssetCollections(
            with: .smartAlbum,
            subtype: .any,
            options: nil
        )
        
        smartAlbums.enumerateObjects { collection, _, _ in
            let count = PHAsset.fetchAssets(in: collection, options: nil).count
            if count > 0 {
                collections.append(collection)
            }
        }
        
        // 사용자 앨범
        let userAlbums = PHAssetCollection.fetchAssetCollections(
            with: .album,
            subtype: .any,
            options: nil
        )
        
        userAlbums.enumerateObjects { collection, _, _ in
            let count = PHAsset.fetchAssets(in: collection, options: nil).count
            if count > 0 {
                collections.append(collection)
            }
        }
        
        albums = collections
    }
    
    // MARK: - Get Thumbnail
    func getThumbnail(for asset: PHAsset, size: CGSize) async -> UIImage? {
        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.isNetworkAccessAllowed = true
        options.isSynchronous = false
        
        return await withCheckedContinuation { continuation in
            imageManager.requestImage(
                for: asset,
                targetSize: size,
                contentMode: .aspectFill,
                options: options
            ) { image, _ in
                continuation.resume(returning: image)
            }
        }
    }
    
    // MARK: - Get Full Image
    func getFullImage(for asset: PHAsset) async -> UIImage? {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        options.isSynchronous = false
        
        return await withCheckedContinuation { continuation in
            imageManager.requestImage(
                for: asset,
                targetSize: PHImageManagerMaximumSize,
                contentMode: .aspectFit,
                options: options
            ) { image, _ in
                continuation.resume(returning: image)
            }
        }
    }
    
    // MARK: - Get Image Data
    func getImageData(for asset: PHAsset) async -> Data? {
        let options = PHImageRequestOptions()
        options.isNetworkAccessAllowed = true
        options.isSynchronous = false
        
        return await withCheckedContinuation { continuation in
            imageManager.requestImageDataAndOrientation(for: asset, options: options) { data, _, _, _ in
                continuation.resume(returning: data)
            }
        }
    }
    
    // MARK: - Selection
    func toggleSelection(_ asset: PHAsset) {
        if selectedPhotos.contains(asset.localIdentifier) {
            selectedPhotos.remove(asset.localIdentifier)
        } else {
            selectedPhotos.insert(asset.localIdentifier)
        }
    }
    
    func selectAll() {
        selectedPhotos = Set(photos.map { $0.localIdentifier })
    }
    
    func deselectAll() {
        selectedPhotos.removeAll()
    }
    
    func getSelectedAssets() -> [PHAsset] {
        return photos.filter { selectedPhotos.contains($0.localIdentifier) }
    }
    
    // MARK: - Save Modified Image
    func saveModifiedImage(originalAsset: PHAsset, newImageData: Data, newMetadata: [String: Any]?) async throws {
        try await PHPhotoLibrary.shared().performChanges {
            // 새 이미지로 에셋 생성
            let creationRequest = PHAssetCreationRequest.forAsset()
            
            let options = PHAssetResourceCreationOptions()
            creationRequest.addResource(with: .photo, data: newImageData, options: options)
            
            // 원본의 생성일 유지 (옵션)
            if let creationDate = originalAsset.creationDate {
                creationRequest.creationDate = creationDate
            }
        }
    }
    
    // MARK: - Export Image Without Metadata
    func exportImageWithoutLocation(asset: PHAsset) async -> Data? {
        guard let imageData = await getImageData(for: asset) else { return nil }
        return MetadataManager.removeLocationMetadata(from: imageData)
    }
}

// MARK: - PHAsset Extension
extension PHAsset {
    var formattedCreationDate: String {
        guard let date = creationDate else { return "알 수 없음" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "ko_KR")
        return formatter.string(from: date)
    }
    
    var formattedFileSize: String {
        let resources = PHAssetResource.assetResources(for: self)
        guard let resource = resources.first,
              let fileSize = resource.value(forKey: "fileSize") as? Int64 else {
            return "알 수 없음"
        }
        
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: fileSize)
    }
    
    var fileName: String {
        let resources = PHAssetResource.assetResources(for: self)
        return resources.first?.originalFilename ?? "Unknown"
    }
}
