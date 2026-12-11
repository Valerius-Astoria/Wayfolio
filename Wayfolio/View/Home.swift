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
    @Environment(AuthSession.self) private var session
    @Query private var users: [User]
    @State private var isSheetPresented = true
    @State private var isTabPresented = true

    private var currentUser: User? {
        guard let uid = session.uid else { return nil }
        return users.first { $0.uid == uid }
    }

    var body: some View {
        MapView()
            .environment(mapModel)
            .sheet(isPresented: $isSheetPresented) {
                TabView(selection: $mapModel.selectedSheetTab.animation(nil)) {
                    Tab("Map", systemImage: "map", value: .map) {
                        SearchSheet()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background {
                                InstantTabSwitchHook(
                                    selection: $mapModel.selectedSheetTab,
                                    tabs: [.map, .user],
                                    isTabBarHidden: !isTabPresented
                                )
                            }
                    }

                    Tab("User", systemImage: "person.fill", value: .user) {
                        Group {
                            if let user = currentUser {
                                UserView(user: user)
                            } else {
                                ProgressView()
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background {
                            InstantTabSwitchHook(
                                selection: $mapModel.selectedSheetTab,
                                tabs: [.map, .user],
                                isTabBarHidden: !isTabPresented
                            )
                        }
                    }
                }
                .transaction(value: mapModel.selectedSheetTab) { transaction in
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
    }
}

#Preview {
    Home(mapModel: MapModel())
        .modelContainer(SampleData.shared.modelContainer)
        .environment(AuthSession())
}
