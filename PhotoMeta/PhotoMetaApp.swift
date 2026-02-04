//
//  PhotoMetaApp.swift
//  PhotoMeta
//
//  사진 메타데이터 편집기 - EXIF 삭제/수정, 위치정보 제거, 촬영일 변경
//

import SwiftUI

@main
struct PhotoMetaApp: App {
    @StateObject private var photoManager = PhotoManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(photoManager)
        }
    }
}
