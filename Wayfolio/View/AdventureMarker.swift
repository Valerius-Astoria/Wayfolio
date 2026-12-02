import MapKit
import SwiftUI

struct AdventureMarker: MapContent {
    let adventure: Adventure
    let coordinate: CLLocationCoordinate2D

    var body: some MapContent {
        if let data = adventure.image,
           let thumbnail = UIImage(data: data)?.preparingThumbnail(of: CGSize(width: 96, height: 120)) {
            Annotation(coordinate: coordinate, anchor: .bottom) {
                VStack(spacing: -4) {
                    Image(uiImage: thumbnail)
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 32, height: 40)
                        .clipShape(.rect(cornerRadius: 4))
                    Rectangle()
                        .fill(.white)
                        .frame(width: 8, height: 8)
                        .rotationEffect(.degrees(45))
                        .zIndex(-1)
                }
                .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
                .accessibilityLabel(adventure.name)
            } label: {
                EmptyView()
            }
        } else {
            Marker(adventure.name, systemImage: "mappin", coordinate: coordinate)
        }
    }
}
