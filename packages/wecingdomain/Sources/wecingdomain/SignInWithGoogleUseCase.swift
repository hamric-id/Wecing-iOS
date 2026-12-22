//
//  SignInWithGoogleUseCase.swift
//  wecingdomain
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//


import Foundation

public struct SignInWithGoogleUseCase: Sendable {
    private let repository: AuthRepositoryProtocol

    public init(repository: AuthRepositoryProtocol) {
        self.repository = repository
    }

    public func execute(idToken: String) async throws -> AuthUser {
        let trimmed = idToken.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw AuthError.invalidCredentials
        }
        return try await repository.signInWithGoogle(idToken: trimmed)
    }
}
