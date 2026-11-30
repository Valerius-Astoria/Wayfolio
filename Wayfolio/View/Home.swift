//
//  Home.swift
//  Wayfolio
//
//  Created by ZAKA on 11/30/26.
//

import SwiftUI
import SwiftData

struct Home: View {
    @Bindable var mapModel: MapModel
    @State private var isSheetPresented = true
    @State private var isTabPresented = true

    var body: some View {
        MapView()
            .environment(mapModel)
            .sheet(isPresented: $isSheetPresented) {
                TabView {
                    Tab("Map", systemImage: "map") {
                        SearchSheet()
                            .toolbarVisibility(isTabPresented ? .visible : .hidden, for: .tabBar)
                    }

                    Tab("User", systemImage: "person.fill") {
                        Text("User Detail")
                            .toolbarVisibility(isTabPresented ? .visible : .hidden, for: .tabBar)
                    }
                }
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                } action: { height in
                    var transaction = Transaction()
                    transaction.disablesAnimations = true
                    withTransaction(transaction) {
                        mapModel.sheetHeight = height
                    }
                }
                .presentationDetents([.fraction(0.15), .medium, .large], selection: $mapModel.sheetDetent)
                .presentationBackgroundInteraction(.enabled(upThrough: .medium))
                .interactiveDismissDisabled()
                .environment(mapModel)
                .onChange(of: mapModel.sheetDetent) { _, newValue in
                    isTabPresented = newValue != .fraction(0.15)
                }
            }
    }
}

#Preview {
    Home(mapModel: MapModel())
        .modelContainer(SampleData.shared.modelContainer)
}
