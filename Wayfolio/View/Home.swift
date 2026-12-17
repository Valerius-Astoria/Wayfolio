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
    var preferredTheme: ColorScheme? = nil
    @Query private var users: [User]
    @Environment(SyncEngine.self) private var sync: SyncEngine?
    @State private var isSheetPresented = true
    @State private var isTabPresented = true

    private var currentUser: User? {
        users.first { $0.modelContext != nil && !$0.isDeleted && $0.isSignedInUser }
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
                            if let user = currentUser, sync?.isResetting != true {
                                UserView(user: user)
                                    .id(user.persistentModelID)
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
                // The sheet has its own presentation-level color scheme.
                .preferredColorScheme(preferredTheme)
                .onChange(of: mapModel.sheetDetent) { _, newValue in
                    isTabPresented = newValue != .fraction(0.15)
                }
            }
            // The sheet is permanent. If a nested presentation tears down and dismisses it, bring it back.
            .onChange(of: isSheetPresented) { _, isPresented in
                if !isPresented { isSheetPresented = true }
            }
            .preferredColorScheme(preferredTheme)
    }
}

#Preview {
    Home(mapModel: MapModel())
        .modelContainer(SampleData.shared.modelContainer)
}
