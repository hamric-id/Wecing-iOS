//
//  APIClient.swift
//  wecingdata
//
//  Created by Muhammad Hamzah Robbani on 22/12/26.
//

import Foundation

public struct APIClient: Sendable {
    private let session: URLSession
    private let baseURL: URL

    public init(baseURL: URL, session: URLSession = .shared) throws {
        guard baseURL.scheme?.lowercased() == "https" else {
            throw NetworkError.insecureScheme
        }
        self.baseURL = baseURL
        self.session = session
    }
    
    public func get<Response: Decodable>(
       path: String,
       bearerToken: String? = nil
   ) async throws -> Response {
       let request = try makeRequest(method: "GET", path: path, bodyData: nil, bearerToken: bearerToken)
       return try await execute(request)
   }

    public func post<Body: Encodable, Response: Decodable>(
        path: String,
        body: Body,
        bearerToken: String? = nil
    ) async throws -> Response {
        let bodyData = try JSONEncoder().encode(body)
        let request = try makeRequest(method: "POST", path: path, bodyData: bodyData, bearerToken: bearerToken)
        return try await execute(request)
    }

    private func makeRequest(
        method: String,
        path: String,
        bodyData: Data?,
        bearerToken: String?
    ) throws -> URLRequest {
        let cleanedPath = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let url = baseURL.appending(path: cleanedPath)
        guard url.scheme?.lowercased() == "https" else {
            throw NetworkError.insecureScheme
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 30

        if bodyData != nil {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = bodyData
        }

        if let bearerToken, !bearerToken.isEmpty {
            request.setValue("Bearer \(bearerToken)", forHTTPHeaderField: "Authorization")
        }

        return request
    }

    private func execute<Response: Decodable>(_ request: URLRequest) async throws -> Response {
        logRequest(request)

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }

        logResponse(httpResponse, data: data)

        guard (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.httpStatus(httpResponse.statusCode)
        }

        do {
            return try JSONDecoder().decode(Response.self, from: data)
        } catch {
            AppLog.debug(AppLog.net, "decode error for \(Response.self): \(error)")
            throw NetworkError.decodingFailed
        }
    }

    private func redactedHeaders(_ headers: [String: String]?) -> [String: String] {
        var copy = headers ?? [:]
        if copy["Authorization"] != nil {
            copy["Authorization"] = "Bearer <REDACTED>"
        }
        return copy
    }

    private func logRequest(_ request: URLRequest) {
        let method = request.httpMethod ?? "GET"
        let urlString = request.url?.absoluteString ?? "<nil>"
        let headers = redactedHeaders(request.allHTTPHeaderFields)
        let bodyText = request.httpBody.flatMap { String(data: $0, encoding: .utf8) } ?? "<empty>"
        AppLog.debug(AppLog.net, "-> \(method) \(urlString) headers=\(headers) body=\(bodyText)")
    }

    private func logResponse(_ response: HTTPURLResponse, data: Data) {
        let urlString = response.url?.absoluteString ?? "<nil>"
        let bodyText = String(data: data, encoding: .utf8).map { String($0.prefix(2000)) } ?? "<binary>"
        AppLog.debug(AppLog.net, "<- \(response.statusCode) \(urlString) body=\(bodyText)")
    }
}
