import SwiftUI
import MapKit
import CoreLocation

struct ViewLocationView: View {
    var latitude: Double
    var longitude: Double

    @State private var region: MKCoordinateRegion

    private struct LocationPin: Identifiable {
        let id = UUID()
        let coordinate: CLLocationCoordinate2D
    }

    private var pin: [LocationPin] {
        [LocationPin(coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude))]
    }

    init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
        let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        _region = State(initialValue: MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        ))
    }

    var body: some View {
        Map(coordinateRegion: $region, annotationItems: pin) { item in
            MapMarker(coordinate: item.coordinate, tint: .red)
        }
        .navigationTitle("Expense Location")
        .navigationBarTitleDisplayMode(.inline)
    }
}
