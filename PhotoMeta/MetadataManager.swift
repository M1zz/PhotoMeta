//
//  MetadataManager.swift
//  PhotoMeta
//
//  EXIF/TIFF/GPS 메타데이터 처리
//

import UIKit
import ImageIO
import CoreLocation

class MetadataManager {
    
    // MARK: - Read Metadata
    static func readMetadata(from data: Data) -> PhotoMetadata? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else {
            return nil
        }
        
        var metadata = PhotoMetadata()
        
        // EXIF 데이터
        if let exif = properties[kCGImagePropertyExifDictionary as String] as? [String: Any] {
            metadata.exif = ExifData(
                make: nil,
                model: nil,
                dateTimeOriginal: exif[kCGImagePropertyExifDateTimeOriginal as String] as? String,
                dateTimeDigitized: exif[kCGImagePropertyExifDateTimeDigitized as String] as? String,
                exposureTime: exif[kCGImagePropertyExifExposureTime as String] as? Double,
                fNumber: exif[kCGImagePropertyExifFNumber as String] as? Double,
                isoSpeedRatings: (exif[kCGImagePropertyExifISOSpeedRatings as String] as? [Int])?.first,
                focalLength: exif[kCGImagePropertyExifFocalLength as String] as? Double,
                focalLengthIn35mm: exif[kCGImagePropertyExifFocalLenIn35mmFilm as String] as? Int,
                flash: exif[kCGImagePropertyExifFlash as String] as? Int,
                whiteBalance: exif[kCGImagePropertyExifWhiteBalance as String] as? Int,
                lensModel: exif[kCGImagePropertyExifLensModel as String] as? String,
                colorSpace: exif[kCGImagePropertyExifColorSpace as String] as? Int,
                pixelXDimension: exif[kCGImagePropertyExifPixelXDimension as String] as? Int,
                pixelYDimension: exif[kCGImagePropertyExifPixelYDimension as String] as? Int,
                software: nil,
                userComment: exif[kCGImagePropertyExifUserComment as String] as? String
            )
        }
        
        // TIFF 데이터
        if let tiff = properties[kCGImagePropertyTIFFDictionary as String] as? [String: Any] {
            metadata.exif?.make = tiff[kCGImagePropertyTIFFMake as String] as? String
            metadata.exif?.model = tiff[kCGImagePropertyTIFFModel as String] as? String
            metadata.exif?.software = tiff[kCGImagePropertyTIFFSoftware as String] as? String
            
            metadata.tiff = TiffData(
                make: tiff[kCGImagePropertyTIFFMake as String] as? String,
                model: tiff[kCGImagePropertyTIFFModel as String] as? String,
                software: tiff[kCGImagePropertyTIFFSoftware as String] as? String,
                orientation: tiff[kCGImagePropertyTIFFOrientation as String] as? Int,
                xResolution: tiff[kCGImagePropertyTIFFXResolution as String] as? Int,
                yResolution: tiff[kCGImagePropertyTIFFYResolution as String] as? Int,
                copyright: tiff[kCGImagePropertyTIFFCopyright as String] as? String,
                artist: tiff[kCGImagePropertyTIFFArtist as String] as? String
            )
        }
        
        // GPS 데이터
        if let gps = properties[kCGImagePropertyGPSDictionary as String] as? [String: Any] {
            let latitude = gps[kCGImagePropertyGPSLatitude as String] as? Double ?? 0
            let latitudeRef = gps[kCGImagePropertyGPSLatitudeRef as String] as? String ?? "N"
            let longitude = gps[kCGImagePropertyGPSLongitude as String] as? Double ?? 0
            let longitudeRef = gps[kCGImagePropertyGPSLongitudeRef as String] as? String ?? "E"
            
            let signedLatitude = latitudeRef == "S" ? -latitude : latitude
            let signedLongitude = longitudeRef == "W" ? -longitude : longitude
            
            metadata.gps = GPSData(
                latitude: signedLatitude,
                longitude: signedLongitude,
                altitude: gps[kCGImagePropertyGPSAltitude as String] as? Double,
                timestamp: gps[kCGImagePropertyGPSTimeStamp as String] as? String,
                datestamp: gps[kCGImagePropertyGPSDateStamp as String] as? String
            )
        }
        
        // IPTC 데이터
        if let iptc = properties[kCGImagePropertyIPTCDictionary as String] as? [String: Any] {
            metadata.iptc = IPTCData(
                caption: iptc[kCGImagePropertyIPTCCaptionAbstract as String] as? String,
                keywords: iptc[kCGImagePropertyIPTCKeywords as String] as? [String],
                copyright: iptc[kCGImagePropertyIPTCCopyrightNotice as String] as? String,
                creator: iptc[kCGImagePropertyIPTCByline as String] as? String,
                dateCreated: iptc[kCGImagePropertyIPTCDateCreated as String] as? String
            )
        }
        
        // 파일 정보
        metadata.fileSize = data.count
        metadata.pixelWidth = properties[kCGImagePropertyPixelWidth as String] as? Int
        metadata.pixelHeight = properties[kCGImagePropertyPixelHeight as String] as? Int
        metadata.colorModel = properties[kCGImagePropertyColorModel as String] as? String
        metadata.dpiWidth = properties[kCGImagePropertyDPIWidth as String] as? Int
        metadata.dpiHeight = properties[kCGImagePropertyDPIHeight as String] as? Int
        
        // 원본 딕셔너리 저장
        metadata.rawProperties = properties
        
        return metadata
    }
    
    // MARK: - Remove Location Metadata
    static func removeLocationMetadata(from data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let type = CGImageSourceGetType(source),
              var properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else {
            return nil
        }
        
        // GPS 데이터 제거
        properties.removeValue(forKey: kCGImagePropertyGPSDictionary as String)
        
        // EXIF에서 GPS 관련 제거
        if var exif = properties[kCGImagePropertyExifDictionary as String] as? [String: Any] {
            exif.removeValue(forKey: kCGImagePropertyExifGPSAreaInformation as String)
            properties[kCGImagePropertyExifDictionary as String] = exif
        }
        
        return createImage(from: source, type: type, properties: properties)
    }
    
    // MARK: - Remove All Metadata
    static func removeAllMetadata(from data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let type = CGImageSourceGetType(source) else {
            return nil
        }
        
        // 최소한의 메타데이터만 유지
        let minimalProperties: [String: Any] = [
            kCGImagePropertyOrientation as String: 1 // 방향 정보만 유지
        ]
        
        return createImage(from: source, type: type, properties: minimalProperties)
    }
    
    // MARK: - Modify Date
    static func modifyDate(in data: Data, newDate: Date) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let type = CGImageSourceGetType(source),
              var properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else {
            return nil
        }
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
        let dateString = formatter.string(from: newDate)
        
        // EXIF 날짜 수정
        var exif = properties[kCGImagePropertyExifDictionary as String] as? [String: Any] ?? [:]
        exif[kCGImagePropertyExifDateTimeOriginal as String] = dateString
        exif[kCGImagePropertyExifDateTimeDigitized as String] = dateString
        properties[kCGImagePropertyExifDictionary as String] = exif
        
        // TIFF 날짜 수정
        var tiff = properties[kCGImagePropertyTIFFDictionary as String] as? [String: Any] ?? [:]
        tiff[kCGImagePropertyTIFFDateTime as String] = dateString
        properties[kCGImagePropertyTIFFDictionary as String] = tiff
        
        // IPTC 날짜 수정
        var iptc = properties[kCGImagePropertyIPTCDictionary as String] as? [String: Any] ?? [:]
        let iptcDateFormatter = DateFormatter()
        iptcDateFormatter.dateFormat = "yyyyMMdd"
        let iptcTimeFormatter = DateFormatter()
        iptcTimeFormatter.dateFormat = "HHmmssZZZZZ"
        iptc[kCGImagePropertyIPTCDateCreated as String] = iptcDateFormatter.string(from: newDate)
        iptc[kCGImagePropertyIPTCTimeCreated as String] = iptcTimeFormatter.string(from: newDate)
        properties[kCGImagePropertyIPTCDictionary as String] = iptc
        
        return createImage(from: source, type: type, properties: properties)
    }
    
    // MARK: - Modify Location
    static func modifyLocation(in data: Data, latitude: Double, longitude: Double, altitude: Double? = nil) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let type = CGImageSourceGetType(source),
              var properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else {
            return nil
        }
        
        var gps: [String: Any] = [:]
        
        // 위도
        gps[kCGImagePropertyGPSLatitude as String] = abs(latitude)
        gps[kCGImagePropertyGPSLatitudeRef as String] = latitude >= 0 ? "N" : "S"
        
        // 경도
        gps[kCGImagePropertyGPSLongitude as String] = abs(longitude)
        gps[kCGImagePropertyGPSLongitudeRef as String] = longitude >= 0 ? "E" : "W"
        
        // 고도
        if let altitude = altitude {
            gps[kCGImagePropertyGPSAltitude as String] = abs(altitude)
            gps[kCGImagePropertyGPSAltitudeRef as String] = altitude >= 0 ? 0 : 1
        }
        
        properties[kCGImagePropertyGPSDictionary as String] = gps
        
        return createImage(from: source, type: type, properties: properties)
    }
    
    // MARK: - Add Copyright
    static func addCopyright(to data: Data, copyright: String, artist: String?) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let type = CGImageSourceGetType(source),
              var properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else {
            return nil
        }
        
        // TIFF 저작권
        var tiff = properties[kCGImagePropertyTIFFDictionary as String] as? [String: Any] ?? [:]
        tiff[kCGImagePropertyTIFFCopyright as String] = copyright
        if let artist = artist {
            tiff[kCGImagePropertyTIFFArtist as String] = artist
        }
        properties[kCGImagePropertyTIFFDictionary as String] = tiff
        
        // IPTC 저작권
        var iptc = properties[kCGImagePropertyIPTCDictionary as String] as? [String: Any] ?? [:]
        iptc[kCGImagePropertyIPTCCopyrightNotice as String] = copyright
        if let artist = artist {
            iptc[kCGImagePropertyIPTCByline as String] = artist
        }
        properties[kCGImagePropertyIPTCDictionary as String] = iptc
        
        return createImage(from: source, type: type, properties: properties)
    }
    
    // MARK: - Modify Custom Metadata
    static func modifyMetadata(in data: Data, modifications: MetadataModifications) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let type = CGImageSourceGetType(source),
              var properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else {
            return nil
        }
        
        // GPS 제거
        if modifications.removeLocation {
            properties.removeValue(forKey: kCGImagePropertyGPSDictionary as String)
        }
        
        // 날짜 변경
        if let newDate = modifications.newDate {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
            let dateString = formatter.string(from: newDate)
            
            var exif = properties[kCGImagePropertyExifDictionary as String] as? [String: Any] ?? [:]
            exif[kCGImagePropertyExifDateTimeOriginal as String] = dateString
            exif[kCGImagePropertyExifDateTimeDigitized as String] = dateString
            properties[kCGImagePropertyExifDictionary as String] = exif
            
            var tiff = properties[kCGImagePropertyTIFFDictionary as String] as? [String: Any] ?? [:]
            tiff[kCGImagePropertyTIFFDateTime as String] = dateString
            properties[kCGImagePropertyTIFFDictionary as String] = tiff
        }
        
        // 저작권 추가
        if let copyright = modifications.copyright {
            var tiff = properties[kCGImagePropertyTIFFDictionary as String] as? [String: Any] ?? [:]
            tiff[kCGImagePropertyTIFFCopyright as String] = copyright
            if let artist = modifications.artist {
                tiff[kCGImagePropertyTIFFArtist as String] = artist
            }
            properties[kCGImagePropertyTIFFDictionary as String] = tiff
        }
        
        // 카메라 정보 제거
        if modifications.removeCameraInfo {
            var tiff = properties[kCGImagePropertyTIFFDictionary as String] as? [String: Any] ?? [:]
            tiff.removeValue(forKey: kCGImagePropertyTIFFMake as String)
            tiff.removeValue(forKey: kCGImagePropertyTIFFModel as String)
            tiff.removeValue(forKey: kCGImagePropertyTIFFSoftware as String)
            properties[kCGImagePropertyTIFFDictionary as String] = tiff
            
            var exif = properties[kCGImagePropertyExifDictionary as String] as? [String: Any] ?? [:]
            exif.removeValue(forKey: kCGImagePropertyExifLensModel as String)
            exif.removeValue(forKey: kCGImagePropertyExifLensMake as String)
            properties[kCGImagePropertyExifDictionary as String] = exif
        }
        
        return createImage(from: source, type: type, properties: properties)
    }
    
    // MARK: - Helper: Create Image with Properties
    private static func createImage(from source: CGImageSource, type: CFString, properties: [String: Any]) -> Data? {
        let mutableData = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(mutableData, type, 1, nil) else {
            return nil
        }
        
        CGImageDestinationAddImageFromSource(destination, source, 0, properties as CFDictionary)
        
        guard CGImageDestinationFinalize(destination) else {
            return nil
        }
        
        return mutableData as Data
    }
}

// MARK: - Metadata Modifications
struct MetadataModifications {
    var removeLocation: Bool = false
    var removeCameraInfo: Bool = false
    var removeAllExif: Bool = false
    var newDate: Date?
    var copyright: String?
    var artist: String?
    var newLocation: CLLocationCoordinate2D?
}
