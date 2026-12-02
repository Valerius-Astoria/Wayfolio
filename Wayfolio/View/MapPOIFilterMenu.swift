import MapKit
import SwiftUI

struct MapPOIFilterMenu: View {
    @Binding var selectedCategories: Set<MKPointOfInterestCategory>

    var body: some View {
        Menu {
            Section("Show on Map") {
                categoryToggle("Restaurants", .restaurant)
                categoryToggle("Cafés", .cafe)
                categoryToggle("Hotels", .hotel)
                categoryToggle("Shops", .store)
                categoryToggle("Parks", .park)
                categoryToggle("Museums", .museum)
                categoryToggle("Public Transit", .publicTransport)
                categoryToggle("Parking", .parking)
                categoryToggle("Restrooms", .restroom)
            }
            Button("Show All Categories") {
                selectedCategories.removeAll()
            }
            .disabled(selectedCategories.isEmpty)
        } label: {
            Label("Filter Places", systemImage: "slider.horizontal.3")
                .labelStyle(.iconOnly)
                .font(.headline)
                .foregroundStyle(selectedCategories.isEmpty ? Color.primary : .accentColor)
                .frame(width: 44, height: 44)
        }
        .menuActionDismissBehavior(.disabled)
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
    }

    private func categoryToggle(_ title: LocalizedStringKey, _ category: MKPointOfInterestCategory) -> some View {
        Toggle(title, isOn: Binding(
            get: { selectedCategories.contains(category) },
            set: { isSelected in
                if isSelected {
                    selectedCategories.insert(category)
                } else {
                    selectedCategories.remove(category)
                }
            }
        ))
    }
}
