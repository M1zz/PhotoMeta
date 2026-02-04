//
//  LocationPickerView.swift
//  PhotoMeta
//
//  지도에서 위치 선택
//

import SwiftUI
import MapKit
import CoreLocation

struct LocationPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedCoordinate: CLLocationCoordinate2D?
    
    @State private var position: MapCameraPosition = .automatic
    @State private var searchText = ""
    @State private var searchResults: [MKMapItem] = []
    @State private var selectedLocation: CLLocationCoordinate2D?
    @State private var isSearching = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // 지도
                Map(position: $position) {
                    if let location = selectedLocation {
                        Marker("선택한 위치", coordinate: location)
                            .tint(.blue)
                    }
                }
                .onTapGesture { position in
                    // 탭한 위치 가져오기 (iOS 17+에서는 제한적)
                }
                
                // 중앙 마커
                VStack {
                    Image(systemName: "mappin")
                        .font(.title)
                        .foregroundStyle(.red)
                    
                    Image(systemName: "arrowtriangle.down.fill")
                        .font(.caption)
                        .foregroundStyle(.red)
                        .offset(y: -5)
                }
                
                // 검색 결과
                if !searchResults.isEmpty {
                    VStack {
                        ScrollView {
                            VStack(spacing: 0) {
                                ForEach(searchResults, id: \.self) { item in
                                    Button {
                                        selectLocation(item)
                                    } label: {
                                        HStack {
                                            Image(systemName: "mappin.circle.fill")
                                                .foregroundStyle(.red)
                                            
                                            VStack(alignment: .leading) {
                                                Text(item.name ?? "알 수 없는 장소")
                                                    .font(.subheadline)
                                                    .foregroundStyle(.primary)
                                                
                                                if let address = item.placemark.title {
                                                    Text(address)
                                                        .font(.caption)
                                                        .foregroundStyle(.secondary)
                                                        .lineLimit(1)
                                                }
                                            }
                                            
                                            Spacer()
                                        }
                                        .padding()
                                    }
                                    
                                    Divider()
                                }
                            }
                        }
                        .frame(maxHeight: 200)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding()
                        
                        Spacer()
                    }
                }
            }
            .searchable(text: $searchText, prompt: "장소 검색")
            .onSubmit(of: .search) {
                searchLocation()
            }
            .navigationTitle("위치 선택")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("취소") { dismiss() }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("선택") {
                        if let location = selectedLocation {
                            selectedCoordinate = location
                        }
                        dismiss()
                    }
                    .disabled(selectedLocation == nil)
                }
            }
            .safeAreaInset(edge: .bottom) {
                // 선택된 위치 정보
                if let location = selectedLocation {
                    VStack(spacing: 8) {
                        Text("선택한 위치")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        Text(String(format: "%.6f, %.6f", location.latitude, location.longitude))
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.ultraThinMaterial)
                }
            }
        }
    }
    
    private func searchLocation() {
        guard !searchText.isEmpty else { return }
        
        isSearching = true
        
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = searchText
        
        let search = MKLocalSearch(request: request)
        search.start { response, error in
            isSearching = false
            
            if let response = response {
                searchResults = response.mapItems
            }
        }
    }
    
    private func selectLocation(_ item: MKMapItem) {
        selectedLocation = item.placemark.coordinate
        searchResults = []
        
        position = .region(MKCoordinateRegion(
            center: item.placemark.coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        ))
    }
}

// MARK: - Coordinate Display View
struct CoordinateDisplayView: View {
    let coordinate: CLLocationCoordinate2D
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("위도", systemImage: "arrow.up.and.down")
                Spacer()
                Text(formatDMS(coordinate.latitude, isLatitude: true))
                    .font(.system(.subheadline, design: .monospaced))
            }
            
            HStack {
                Label("경도", systemImage: "arrow.left.and.right")
                Spacer()
                Text(formatDMS(coordinate.longitude, isLatitude: false))
                    .font(.system(.subheadline, design: .monospaced))
            }
        }
        .font(.subheadline)
    }
    
    private func formatDMS(_ degrees: Double, isLatitude: Bool) -> String {
        let direction: String
        if isLatitude {
            direction = degrees >= 0 ? "N" : "S"
        } else {
            direction = degrees >= 0 ? "E" : "W"
        }
        
        let absoluteDegrees = abs(degrees)
        let d = Int(absoluteDegrees)
        let m = Int((absoluteDegrees - Double(d)) * 60)
        let s = ((absoluteDegrees - Double(d)) * 60 - Double(m)) * 60
        
        return String(format: "%d°%d'%.2f\"%@", d, m, s, direction)
    }
}

// MARK: - Preview
#Preview {
    LocationPickerView(selectedCoordinate: .constant(nil))
}
