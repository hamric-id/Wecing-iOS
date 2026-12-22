//
//  AuthError.swift
//  wecingdomain
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//

import Foundation

public enum AuthError: Error, Sendable, Equatable {
    case invalidCredentials
    case tokenExpired
    case unauthorized
    case networkUnavailable
    case storageFailure
    case serverRejected(code: Int)
    case unknown
}
