//
//  wecingApp.swift
//  wecing
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//


import SwiftUI
import GoogleSignIn

@main
struct wecingApp: App {
    private let container = AppContainer()

    var body: some Scene {
        WindowGroup {
            LoginView(viewModel: container.makeAuthViewModel())
                .onOpenURL { url in
                    GIDSignIn.sharedInstance.handle(url)
                }
        }
    }
}
