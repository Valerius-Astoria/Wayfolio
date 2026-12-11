//
//  AppDelegate.swift
//  Wayfolio
//
//  Created by ZAKA on 11/29/26.
//

import DataConnectGenerated
import FirebaseAuth
import FirebaseCore
import FirebaseDataConnect
import SwiftUI

class AppDelegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    FirebaseApp.configure()
    #if DEBUG
    Auth.auth().useEmulator(withHost: "127.0.0.1", port: 9099)
    DataConnect.exampleConnector.useEmulator(host: "127.0.0.1", port: 9399)
    #endif
    return true
  }
}
