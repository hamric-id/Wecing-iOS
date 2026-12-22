//
//  GoogleSignInProviding.swift
//  wecing
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//


import UIKit
import GoogleSignIn

protocol GoogleSignInProviding: Sendable {
    @MainActor func requestIDToken(presenting viewController: UIViewController) async throws -> String
}

enum GoogleSignInError: Error {
    case missingPresentingController
    case missingIDToken
}

final class SDKGoogleSignInProvider: GoogleSignInProviding {
    @MainActor
    func requestIDToken(presenting viewController: UIViewController) async throws -> String {
        let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: viewController)
        guard let token = result.user.idToken?.tokenString, !token.isEmpty else {
            throw GoogleSignInError.missingIDToken
        }
        return token
    }
}

@MainActor
func topViewController() -> UIViewController? {
    guard
        let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
        let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
    else {
        return nil
    }

    var current = root
    while let presented = current.presentedViewController {
        current = presented
    }
    return current
}
