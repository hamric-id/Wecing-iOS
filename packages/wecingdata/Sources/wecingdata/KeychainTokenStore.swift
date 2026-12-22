//
//  KeychainTokenStore.swift
//  wecingdata
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//


import Foundation
import Security
import wecingdomain

import Foundation
import Security
import wecingdomain

private struct StoredSession: Codable {
    let accessToken: String
    let refreshToken: String?
    let expiresIn: Int?
}

public actor KeychainTokenStore: TokenStoreProtocol {
    private let service: String
    private let account = "auth_session"

    public init(service: String) {
        self.service = service
    }

    public func saveSession(_ session: AuthSession) async throws {
        let payload = StoredSession(
            accessToken: session.accessToken,
            refreshToken: session.refreshToken,
            expiresIn: session.expiresIn
        )
        let data = try JSONEncoder().encode(payload)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw AuthError.storageFailure
            }
        } else if updateStatus != errSecSuccess {
            throw AuthError.storageFailure
        }
    }

    public func loadSession() async throws -> AuthSession? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess, let data = item as? Data else {
            throw AuthError.storageFailure
        }

        let decoded = try JSONDecoder().decode(StoredSession.self, from: data)
        return AuthSession(
            accessToken: decoded.accessToken,
            refreshToken: decoded.refreshToken,
            expiresIn: decoded.expiresIn
        )
    }

    public func clearSession() async throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw AuthError.storageFailure
        }
    }
}
