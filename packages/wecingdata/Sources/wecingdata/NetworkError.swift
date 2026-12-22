//
//  NetworkError.swift
//  wecingdata
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//


import Foundation

public enum NetworkError: Error, Sendable {
    case insecureScheme
    case invalidResponse
    case httpStatus(Int)
    case decodingFailed
}
