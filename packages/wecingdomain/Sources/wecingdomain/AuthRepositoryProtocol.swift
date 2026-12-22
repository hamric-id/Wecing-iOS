//
//  AuthRepositoryProtocol.swift
//  wecingdomain
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//


import Foundation

public protocol AuthRepositoryProtocol: Sendable {
    func signInWithGoogle(idToken: String) async throws -> AuthUser
    func refreshSession() async throws -> AuthSession
    func currentUser() async throws -> AuthUser
    func logout() async throws
}
