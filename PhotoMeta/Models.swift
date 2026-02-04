//
//  Models.swift
//  PhotoMeta
//
//  데이터 모델 정의
//

import Foundation
import CoreLocation

// MARK: - Photo Metadata
struct PhotoMetadata {
    var exif: ExifData?
    var tiff: TiffData?
    var gps: GPSData?
    var iptc: IPTCData?
    
    var fileSize: Int?
    var pixelWidth: Int?
    var pixelHeight: Int?
    var colorModel: String?
    var dpiWidth: Int?
    var dpiHeight: Int?
    
    var rawProperties: [String: Any]?
    
    var hasLocation: Bool {
        gps != nil && gps?.latitude != 0 && gps?.longitude != 0
    }
    
    var formattedFileSize: String {
        guard let size = fileSize else { return "알 수 없음" }
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(size))
    }
    
    var resolution: String {
        guard let width = pixelWidth, let height = pixelHeight else { return "알 수 없음" }
        return "\(width) × \(height)"
    }
}

// MARK: - EXIF Data
struct ExifData {
    var make: String?
    var model: String?
    var dateTimeOriginal: String?
    var dateTimeDigitized: String?
    var exposureTime: Double?
    var fNumber: Double?
    var isoSpeedRatings: Int?
    var focalLength: Double?
    var focalLengthIn35mm: Int?
    var flash: Int?
    var whiteBalance: Int?
    var lensModel: String?
    var colorSpace: Int?
    var pixelXDimension: Int?
    var pixelYDimension: Int?
    var software: String?
    var userComment: String?
    
    var formattedExposure: String? {
        guard let exposure = exposureTime else { return nil }
        if exposure >= 1 {
            return String(format: "%.1f초", exposure)
        } else {
            let denominator = Int(1.0 / exposure)
            return "1/\(denominator)초"
        }
    }
    
    var formattedAperture: String? {
        guard let f = fNumber else { return nil }
        return String(format: "f/%.1f", f)
    }
    
    var formattedISO: String? {
        guard let iso = isoSpeedRatings else { return nil }
        return "ISO \(iso)"
    }
    
    var formattedFocalLength: String? {
        guard let focal = focalLength else { return nil }
        if let equivalent = focalLengthIn35mm {
            return String(format: "%.0fmm (35mm: %dmm)", focal, equivalent)
        }
        return String(format: "%.0fmm", focal)
    }
    
    var flashDescription: String? {
        guard let flash = flash else { return nil }
        switch flash {
        case 0: return "플래시 미사용"
        case 1, 5, 7: return "플래시 발광"
        case 16: return "플래시 미사용 (강제)"
        case 24: return "자동 (발광 안함)"
        case 25: return "자동 (발광)"
        default: return "플래시 (\(flash))"
        }
    }
    
    var camera: String {
        let parts = [make, model].compactMap { $0 }
        return parts.isEmpty ? "알 수 없음" : parts.joined(separator: " ")
    }
    
    var formattedDate: String? {
        guard let dateString = dateTimeOriginal else { return nil }
        
        let inputFormatter = DateFormatter()
        inputFormatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
        
        guard let date = inputFormatter.date(from: dateString) else { return dateString }
        
        let outputFormatter = DateFormatter()
        outputFormatter.dateStyle = .long
        outputFormatter.timeStyle = .medium
        outputFormatter.locale = Locale(identifier: "ko_KR")
        
        return outputFormatter.string(from: date)
    }
    
    var originalDate: Date? {
        guard let dateString = dateTimeOriginal else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
        return formatter.date(from: dateString)
    }
}

// MARK: - TIFF Data
struct TiffData {
    var make: String?
    var model: String?
    var software: String?
    var orientation: Int?
    var xResolution: Int?
    var yResolution: Int?
    var copyright: String?
    var artist: String?
    
    var orientationDescription: String? {
        guard let orientation = orientation else { return nil }
        switch orientation {
        case 1: return "정상"
        case 2: return "좌우 반전"
        case 3: return "180° 회전"
        case 4: return "상하 반전"
        case 5: return "90° 시계방향 + 좌우 반전"
        case 6: return "90° 시계방향"
        case 7: return "90° 반시계방향 + 좌우 반전"
        case 8: return "90° 반시계방향"
        default: return "\(orientation)"
        }
    }
}

// MARK: - GPS Data
struct GPSData {
    var latitude: Double
    var longitude: Double
    var altitude: Double?
    var timestamp: String?
    var datestamp: String?
    
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    
    var formattedCoordinate: String {
        let latDirection = latitude >= 0 ? "N" : "S"
        let lonDirection = longitude >= 0 ? "E" : "W"
        
        return String(format: "%.6f° %@, %.6f° %@",
                     abs(latitude), latDirection,
                     abs(longitude), lonDirection)
    }
    
    var formattedAltitude: String? {
        guard let alt = altitude else { return nil }
        return String(format: "%.1f m", alt)
    }
}

// MARK: - IPTC Data
struct IPTCData {
    var caption: String?
    var keywords: [String]?
    var copyright: String?
    var creator: String?
    var dateCreated: String?
}

// MARK: - Metadata Item (For Display)
struct MetadataItem: Identifiable {
    let id = UUID()
    let key: String
    let value: String
    let category: MetadataCategory
    var isEditable: Bool = false
    var isSensitive: Bool = false
}

enum MetadataCategory: String, CaseIterable {
    case basic = "기본 정보"
    case camera = "카메라"
    case exposure = "노출"
    case location = "위치"
    case copyright = "저작권"
    case other = "기타"
    
    var icon: String {
        switch self {
        case .basic: return "doc.text"
        case .camera: return "camera"
        case .exposure: return "sun.max"
        case .location: return "location"
        case .copyright: return "c.circle"
        case .other: return "ellipsis.circle"
        }
    }
}

// MARK: - Quick Action
enum QuickAction: String, CaseIterable, Identifiable {
    case removeLocation = "위치 제거"
    case removeAllMetadata = "전체 삭제"
    case modifyDate = "날짜 수정"
    case addCopyright = "저작권 추가"
    case removeCameraInfo = "카메라 정보 제거"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .removeLocation: return "location.slash"
        case .removeAllMetadata: return "trash"
        case .modifyDate: return "calendar.badge.clock"
        case .addCopyright: return "c.circle"
        case .removeCameraInfo: return "camera.badge.ellipsis"
        }
    }
    
    var description: String {
        switch self {
        case .removeLocation: return "GPS 좌표 제거"
        case .removeAllMetadata: return "모든 EXIF 데이터 삭제"
        case .modifyDate: return "촬영 날짜/시간 변경"
        case .addCopyright: return "저작권 정보 추가"
        case .removeCameraInfo: return "카메라/렌즈 정보 제거"
        }
    }
    
    var color: Color {
        switch self {
        case .removeLocation: return .orange
        case .removeAllMetadata: return .red
        case .modifyDate: return .blue
        case .addCopyright: return .purple
        case .removeCameraInfo: return .gray
        }
    }
}

import SwiftUI

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Processing Result
struct ProcessingResult: Identifiable {
    let id = UUID()
    let assetId: String
    let fileName: String
    var status: ProcessingStatus
    var message: String?
}

enum ProcessingStatus {
    case pending
    case processing
    case success
    case failed
    
    var icon: String {
        switch self {
        case .pending: return "clock"
        case .processing: return "arrow.triangle.2.circlepath"
        case .success: return "checkmark.circle.fill"
        case .failed: return "xmark.circle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .pending: return .gray
        case .processing: return .blue
        case .success: return .green
        case .failed: return .red
        }
    }
}
