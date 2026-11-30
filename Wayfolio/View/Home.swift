//
//  Home.swift
//  Wayfolio
//
//  Created by ZAKA on 11/30/26.
//

import SwiftUI
import SwiftData

private enum HomeTab: Hashable {
    case map
    case user
}

struct Home: View {
    @Bindable var mapModel: MapModel
    @Query(filter: #Predicate<User> { $0.username == "zaka" })
    private var users: [User]
    @Environment(\.modelContext) private var modelContext
    @State private var isSheetPresented = true
    @State private var isTabPresented = true
    @State private var selectedTab: HomeTab = .map

    var body: some View {
        MapView()
            .environment(mapModel)
            .sheet(isPresented: $isSheetPresented) {
                TabView(selection: $selectedTab.animation(nil)) {
                    Tab("Map", systemImage: "map", value: .map) {
                        SearchSheet()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background {
                                InstantTabSwitchHook(
                                    selection: $selectedTab,
                                    tabs: [.map, .user],
                                    isTabBarHidden: !isTabPresented
                                )
                            }
                    }

                    Tab("User", systemImage: "person.fill", value: .user) {
                        Group {
                            if let user = users.first {
                                UserView(user: user)
                            } else {
                                ProgressView()
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background {
                            InstantTabSwitchHook(
                                selection: $selectedTab,
                                tabs: [.map, .user],
                                isTabBarHidden: !isTabPresented
                            )
                        }
                    }
                }
                .transaction(value: selectedTab) { transaction in
                    transaction.disablesAnimations = true
                }
                .geometryGroup()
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
            .onAppear { _ = User.ensureLocal(in: modelContext) }
    }
}

#Preview {
    Home(mapModel: MapModel())
        .modelContainer(SampleData.shared.modelContainer)
}
