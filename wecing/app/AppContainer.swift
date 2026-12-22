//
//  AppContainer.swift
//  wecing
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//


import Foundation
import wecingdomain
import wecingdata

@MainActor
final class AppContainer {
    let tokenStore: TokenStoreProtocol
    let authRepository: AuthRepositoryProtocol
    let signInWithGoogleUseCase: SignInWithGoogleUseCase

    init(baseURL: URL = AppConfig.apiBaseURL) {
        let store = KeychainTokenStore(service: "com.hamric.wecing.auth")
        let apiClient = try! APIClient(baseURL: baseURL)
        let repo = AuthRepository(apiClient: apiClient, tokenStore: store)

        self.tokenStore = store
        self.authRepository = repo
        self.signInWithGoogleUseCase = SignInWithGoogleUseCase(repository: repo)
    }

    func makeAuthViewModel() -> AuthViewModel {
        AuthViewModel(
            signInUseCase: signInWithGoogleUseCase,
            authRepository: authRepository,
            googleSignInProvider: SDKGoogleSignInProvider()
        )
    }
}

enum AppConfig {
    static var apiBaseURL: URL {
        let hostOrPath = (Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let value = (hostOrPath?.isEmpty == false) ? hostOrPath! : "DONT_FORGET_TO_PUT_API_BASE_URL"
        return URL(string: "https://\(value)")!
    }
}
