//
//  FakeAuthRepository.swift
//  wecingdomain
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//


import XCTest
@testable import wecingdomain

private actor FakeAuthRepository: AuthRepositoryProtocol {
    var receivedIDToken: String?
    var result: Result<AuthUser, Error> = .success(
        AuthUser(id: 1, email: "user@example.com", displayName: "Test User")
    )

    func signInWithGoogle(idToken: String) async throws -> AuthUser {
        receivedIDToken = idToken
        return try result.get()
    }

    func refreshSession() async throws -> AuthSession {
        AuthSession(accessToken: "new-access", refreshToken: "new-refresh", expiresIn: 900)
    }

    func currentUser() async throws -> AuthUser {
        try result.get()
    }

    func logout() async throws {}
}

final class SignInWithGoogleUseCaseTests: XCTestCase {
    func testExecuteTrimsTokenAndReturnsUser() async throws {
        let repo = FakeAuthRepository()
        let useCase = SignInWithGoogleUseCase(repository: repo)

        let user = try await useCase.execute(idToken: "  valid-google-token \n")
        let captured = await repo.receivedIDToken

        XCTAssertEqual(captured, "valid-google-token")
        XCTAssertEqual(user.id, 1)
        XCTAssertEqual(user.email, "user@example.com")
    }

    func testExecuteRejectsEmptyOrWhitespaceToken() async {
        let repo = FakeAuthRepository()
        let useCase = SignInWithGoogleUseCase(repository: repo)

        do {
            _ = try await useCase.execute(idToken: "   \n  ")
            XCTFail("Expected AuthError.invalidCredentials")
        } catch let error as AuthError {
            XCTAssertEqual(error, .invalidCredentials)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}
