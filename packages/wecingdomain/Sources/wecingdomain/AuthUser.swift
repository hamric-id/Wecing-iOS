//
//  AuthUser.swift
//  wecingdomain
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//

import Foundation

public struct AuthUser: Sendable, Equatable {
    public let id: Int
    public let email: String
    public let displayName: String?
    public let avatarURL: URL?

    public init(id: Int, email: String, displayName: String? = nil, avatarURL: URL? = nil) {
        self.id = id
        self.email = email
        self.displayName = displayName
        self.avatarURL = avatarURL
    }
}
