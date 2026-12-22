//
//  AuthViewModel.swift
//  wecing
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//

import Foundation
import Observation
import wecingdomain

@MainActor
@Observable
final class AuthViewModel {
    enum State: Equatable {
        case idle
        case loading
        case authenticated(AuthUser)
        case failed(String)
    }

    private(set) var state: State = .idle

    private let signInUseCase: SignInWithGoogleUseCase
    private let authRepository: AuthRepositoryProtocol
    private let googleSignInProvider: GoogleSignInProviding

    init(
        signInUseCase: SignInWithGoogleUseCase,
        authRepository: AuthRepositoryProtocol,
        googleSignInProvider: GoogleSignInProviding
    ) {
        self.signInUseCase = signInUseCase
        self.authRepository = authRepository
        self.googleSignInProvider = googleSignInProvider
    }
    

    func restoreSession() async {
        state = .loading
        do {
            let user = try await authRepository.currentUser()
            state = .authenticated(user)
        } catch {
            state = .idle
        }
    }

    func signInWithGoogle() async {
        state = .loading
        guard let presenter = topViewController() else {
            state = .failed("Unable to present Google Sign-In.")
            return
        }

        do {
            let idToken = try await googleSignInProvider.requestIDToken(presenting: presenter)
            let user = try await signInUseCase.execute(idToken: idToken)
            state = .authenticated(user)
        } catch let error as AuthError {
            state = .failed(userFriendlyMessage(for: error))
        } catch {
            state = .failed("Google Sign-In was cancelled or failed.")
        }
    }

    func signOut() async {
        state = .loading
        do {
            try await authRepository.logout()
            state = .idle
        } catch {
            state = .failed("Failed to clear session securely.")
        }
    }

    private func userFriendlyMessage(for error: AuthError) -> String {
        switch error {
        case .invalidCredentials: return "Invalid sign-in credentials."
        case .tokenExpired: return "Your session expired. Please sign in again."
        case .unauthorized: return "Authentication failed."
        case .networkUnavailable: return "Network unavailable. Check your connection."
        case .storageFailure: return "Secure storage error."
        case .serverRejected: return "Server rejected the request."
        case .unknown: return "Something went wrong. Please try again."
        }
    }
}
