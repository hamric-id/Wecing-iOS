//
//  TokenStoreProtocol.swift
//  wecingdomain
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//


import Foundation

public protocol TokenStoreProtocol: Sendable {
    func saveSession(_ session: AuthSession) async throws
    func loadSession() async throws -> AuthSession?
    func clearSession() async throws
}

public struct AuthSession: Equatable, Sendable {
    public let accessToken: String
    public let refreshToken: String?
    public let expiresIn: Int?

    public init(accessToken: String, refreshToken: String?, expiresIn: Int? = nil) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresIn = expiresIn
    }
}
