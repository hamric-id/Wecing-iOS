//
//  StubGoogleSignInProvider.swift
//  wecing
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//


import XCTest
@testable import wecing
import wecingdomain

private final class StubGoogleSignInProvider: GoogleSignInProviding, @unchecked Sendable {
    var result: Result<String, Error> = .success("google-id-token")

    func requestIDToken(presenting viewController: UIViewController) async throws -> String {
        try result.get()
    }
}

private actor StubAuthRepository: AuthRepositoryProtocol {
    var currentUserResult: Result<AuthUser, Error> = .failure(AuthError.unauthorized)
    var signInResult: Result<AuthUser, Error> = .success(
        AuthUser(id: 1, email: "dev@hamric.com", displayName: "Hamzah")
    )
    var logoutResult: Result<Void, Error> = .success(())
    private(set) var logoutCallCount = 0

    func signInWithGoogle(idToken: String) async throws -> AuthUser {
        try signInResult.get()
    }

    func refreshSession() async throws -> AuthSession {
        AuthSession(accessToken: "new-acc", refreshToken: "new-ref", expiresIn: 900)
    }

    func currentUser() async throws -> AuthUser {
        try currentUserResult.get()
    }

    func logout() async throws {
        logoutCallCount += 1
        try logoutResult.get()
    }
}

@MainActor
final class AuthViewModelTests: XCTestCase {
    func testRestoreSessionSetsAuthenticatedWhenUserExists() async {
        let repo = StubAuthRepository()
        let expected = AuthUser(id: 1, email: "dev@hamric.com", displayName: "Hamzah")
        await repo.setCurrentUserResult(.success(expected))

        let vm = AuthViewModel(
            signInUseCase: SignInWithGoogleUseCase(repository: repo),
            authRepository: repo,
            googleSignInProvider: StubGoogleSignInProvider()
        )

        await vm.restoreSession()
        XCTAssertEqual(vm.state, .authenticated(expected))
    }

    func testRestoreSessionFallsBackToIdleOnUnauthorized() async {
        let repo = StubAuthRepository()
        await repo.setCurrentUserResult(.failure(AuthError.unauthorized))

        let vm = AuthViewModel(
            signInUseCase: SignInWithGoogleUseCase(repository: repo),
            authRepository: repo,
            googleSignInProvider: StubGoogleSignInProvider()
        )

        await vm.restoreSession()
        XCTAssertEqual(vm.state, .idle)
    }

    func testSignOutCallsLogoutAndResetsToIdle() async {
        let repo = StubAuthRepository()
        let vm = AuthViewModel(
            signInUseCase: SignInWithGoogleUseCase(repository: repo),
            authRepository: repo,
            googleSignInProvider: StubGoogleSignInProvider()
        )

        await vm.signOut()
        let count = await repo.logoutCallCount
        XCTAssertEqual(count, 1)
        XCTAssertEqual(vm.state, .idle)
    }

    func testSignOutShowsErrorMessageWhenStorageFails() async {
        let repo = StubAuthRepository()
        await repo.setLogoutResult(.failure(AuthError.storageFailure))

        let vm = AuthViewModel(
            signInUseCase: SignInWithGoogleUseCase(repository: repo),
            authRepository: repo,
            googleSignInProvider: StubGoogleSignInProvider()
        )

        await vm.signOut()
        XCTAssertEqual(vm.state, .failed("Failed to clear session securely."))
    }
}

private extension StubAuthRepository {
    func setCurrentUserResult(_ result: Result<AuthUser, Error>) {
        currentUserResult = result
    }

    func setLogoutResult(_ result: Result<Void, Error>) {
        logoutResult = result
    }
}
