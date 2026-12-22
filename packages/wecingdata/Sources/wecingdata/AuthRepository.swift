//
//  GoogleAuthRequest.swift
//  wecingdata
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//


import Foundation
import wecingdomain

private struct GoogleAuthRequest: Encodable {
    let idToken: String
}

private struct RefreshTokenRequest: Encodable {
    let refreshToken: String
}

private struct LogoutRequest: Encodable {
    let refreshToken: String?
}

private struct EmptyResponse: Decodable {}

private struct UserDTO: Decodable {
    let id: Int
    let email: String
    let name: String?
    let avatarUrl: String?
}

private struct AuthResponseDTO: Decodable {
    let accessToken: String
    let refreshToken: String?
    let expiresIn: Int?
    let user: UserDTO
}

private struct RefreshResponseDTO: Decodable {
    let accessToken: String
    let refreshToken: String?
    let expiresIn: Int?
}

private struct MeResponseDTO: Decodable {
    let user: UserDTO
}

public actor AuthRepository: AuthRepositoryProtocol {
    private let apiClient: APIClient
    private let tokenStore: TokenStoreProtocol
    private var inFlightRefresh: Task<AuthSession, Error>?

    public init(apiClient: APIClient, tokenStore: TokenStoreProtocol) {
        self.apiClient = apiClient
        self.tokenStore = tokenStore
    }

    public func signInWithGoogle(idToken: String) async throws -> AuthUser {
        do {
            let response: AuthResponseDTO = try await apiClient.post(
                path: "auth/google",
                body: GoogleAuthRequest(idToken: idToken)
            )
            let session = AuthSession(
                accessToken: response.accessToken,
                refreshToken: response.refreshToken,
                expiresIn: response.expiresIn
            )
            try await tokenStore.saveSession(session)
            return mapUser(response.user)
        } catch {
            throw mapError(error)
        }
    }

    public func refreshSession() async throws -> AuthSession {
        if let task = inFlightRefresh {
            return try await task.value
        }

        let task = Task<AuthSession, Error> {
            defer { inFlightRefresh = nil }
            guard let existing = try await tokenStore.loadSession(),
                  let refreshToken = existing.refreshToken,
                  !refreshToken.isEmpty else {
                throw AuthError.tokenExpired
            }

            let response: RefreshResponseDTO = try await apiClient.post(
                path: "auth/refresh",
                body: RefreshTokenRequest(refreshToken: refreshToken)
            )
            let updated = AuthSession(
                accessToken: response.accessToken,
                refreshToken: response.refreshToken ?? refreshToken,
                expiresIn: response.expiresIn
            )
            try await tokenStore.saveSession(updated)
            return updated
        }

        inFlightRefresh = task
        return try await task.value
    }

    public func currentUser() async throws -> AuthUser {
        do {
            guard let session = try await tokenStore.loadSession() else {
                throw AuthError.unauthorized
            }
            do {
                let response: MeResponseDTO = try await apiClient.get(
                    path: "auth/me",
                    bearerToken: session.accessToken
                )
                return mapUser(response.user)
            } catch NetworkError.httpStatus(401) {
                let refreshed = try await refreshSession()
                let response: MeResponseDTO = try await apiClient.get(
                    path: "auth/me",
                    bearerToken: refreshed.accessToken
                )
                return mapUser(response.user)
            }
        } catch {
            let mapped = mapError(error)
            if mapped == .unauthorized || mapped == .tokenExpired {
                try? await tokenStore.clearSession()
            }
            throw mapped
        }
    }

    public func logout() async throws {
        let session = try? await tokenStore.loadSession()
        if let session {
            let _: EmptyResponse? = try? await apiClient.post(
                path: "auth/logout",
                body: LogoutRequest(refreshToken: session.refreshToken),
                bearerToken: session.accessToken
            )
        }
        try await tokenStore.clearSession()
    }

    private func mapUser(_ dto: UserDTO) -> AuthUser {
        AuthUser(
            id: dto.id,
            email: dto.email,
            displayName: dto.name,
            avatarURL: dto.avatarUrl.flatMap(URL.init(string:))
        )
    }

    private func mapError(_ error: Error) -> AuthError {
        if let authError = error as? AuthError {
            return authError
        }
        guard let netError = error as? NetworkError else {
            return .unknown
        }
        switch netError {
        case .insecureScheme:
            return .networkUnavailable
        case .invalidResponse, .decodingFailed:
            return .unknown
        case .httpStatus(let code):
            switch code {
            case 400: return .invalidCredentials
            case 401: return .unauthorized
            case 403: return .tokenExpired
            default: return .serverRejected(code: code)
            }
        }
    }
}

