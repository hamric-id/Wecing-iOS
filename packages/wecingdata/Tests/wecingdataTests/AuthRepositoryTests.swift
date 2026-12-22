import XCTest
@testable import wecingdata
import wecingdomain

private actor InMemoryTokenStore: TokenStoreProtocol {
    var session: AuthSession?
    var clearCallCount = 0

    init(initialSession: AuthSession? = nil) {
        self.session = initialSession
    }

    func saveSession(_ session: AuthSession) async throws {
        self.session = session
    }

    func loadSession() async throws -> AuthSession? {
        session
    }

    func clearSession() async throws {
        clearCallCount += 1
        session = nil
    }
}

private actor CallCounts {
    private(set) var me = 0
    private(set) var refresh = 0

    func incrementMe() -> Int {
        me += 1
        return me
    }

    func incrementRefresh() {
        refresh += 1
    }
}

private final class MockURLProtocol: URLProtocol, @unchecked Sendable {
    private static let lock = NSLock()
    private nonisolated(unsafe) static var _handler: (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))?

    static var handler: (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))? {
        get {
            lock.lock()
            defer { lock.unlock() }
            return _handler
        }
        set {
            lock.lock()
            defer { lock.unlock() }
            _handler = newValue
        }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

final class AuthRepositoryTests: XCTestCase {
    private func makeRepository(tokenStore: TokenStoreProtocol) throws -> AuthRepository {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        let session = URLSession(configuration: config)
        let client = try APIClient(baseURL: URL(string: "https://hamric.co/api")!, session: session)
        return AuthRepository(apiClient: client, tokenStore: tokenStore)
    }

    private static func makeResponse(url: URL, statusCode: Int) -> HTTPURLResponse {
        HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: nil, headerFields: nil)!
    }

    override func tearDown() {
        MockURLProtocol.handler = nil
        super.tearDown()
    }

    func testSignInWithGoogleDecodesIntUserIDAndSavesSession() async throws {
        let store = InMemoryTokenStore()
        let repo = try makeRepository(tokenStore: store)

        MockURLProtocol.handler = { request in
            XCTAssertEqual(request.httpMethod, "POST")
            XCTAssertEqual(request.url?.path, "/api/auth/google")

            let json = """
            {
              "accessToken": "acc-1",
              "refreshToken": "ref-1",
              "expiresIn": 900,
              "user": { "id": 42, "email": "dev@hamric.co", "name": "Hamzah" }
            }
            """.data(using: .utf8)!
            return (Self.makeResponse(url: request.url!, statusCode: 200), json)
        }

        let user = try await repo.signInWithGoogle(idToken: "google-id-token")
        let saved = try await store.loadSession()

        XCTAssertEqual(user.id, 42)
        XCTAssertEqual(user.displayName, "Hamzah")
        XCTAssertNil(user.avatarURL)
        XCTAssertEqual(saved?.accessToken, "acc-1")
        XCTAssertEqual(saved?.refreshToken, "ref-1")
    }

    func testCurrentUserRefreshesOnceOn401AndRetries() async throws {
        let store = InMemoryTokenStore(
            initialSession: AuthSession(accessToken: "expired-acc", refreshToken: "ref-1", expiresIn: 900)
        )
        let repo = try makeRepository(tokenStore: store)
        let counts = CallCounts()

        MockURLProtocol.handler = { request in
            switch request.url?.path {
            case "/api/auth/me":
                let sem = DispatchSemaphore(value: 0)
                let holder = LockedInt()
                Task {
                    let v = await counts.incrementMe()
                    holder.set(v)
                    sem.signal()
                }
                sem.wait()

                if holder.get() == 1 {
                    return (Self.makeResponse(url: request.url!, statusCode: 401), Data())
                }
                XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer fresh-acc")
                let json = """
                { "user": { "id": 1, "email": "dev@hamric.co", "name": "Hamzah" } }
                """.data(using: .utf8)!
                return (Self.makeResponse(url: request.url!, statusCode: 200), json)

            case "/api/auth/refresh":
                let sem = DispatchSemaphore(value: 0)
                Task {
                    await counts.incrementRefresh()
                    sem.signal()
                }
                sem.wait()

                let json = """
                { "accessToken": "fresh-acc", "refreshToken": "ref-2", "expiresIn": 900 }
                """.data(using: .utf8)!
                return (Self.makeResponse(url: request.url!, statusCode: 200), json)

            default:
                XCTFail("Unexpected path: \(request.url?.path ?? "nil")")
                throw URLError(.badURL)
            }
        }

        let user = try await repo.currentUser()
        let saved = try await store.loadSession()

        let finalMeCalls = await counts.me
        let finalRefreshCalls = await counts.refresh

        XCTAssertEqual(finalMeCalls, 2)
        XCTAssertEqual(finalRefreshCalls, 1)
        XCTAssertEqual(user.id, 1)
        XCTAssertEqual(saved?.accessToken, "fresh-acc")
        XCTAssertEqual(saved?.refreshToken, "ref-2")
    }

    func testConcurrentCurrentUserRequestsShareSingleRefresh() async throws {
        let store = InMemoryTokenStore(
            initialSession: AuthSession(accessToken: "expired-acc", refreshToken: "ref-1", expiresIn: 900)
        )
        let repo = try makeRepository(tokenStore: store)
        let counts = CallCounts()

        MockURLProtocol.handler = { request in
            switch request.url?.path {
            case "/api/auth/me":
                if request.value(forHTTPHeaderField: "Authorization") == "Bearer expired-acc" {
                    return (Self.makeResponse(url: request.url!, statusCode: 401), Data())
                }
                XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer fresh-acc")
                let json = """
                { "user": { "id": 1, "email": "dev@hamric.co", "name": "Hamzah" } }
                """.data(using: .utf8)!
                return (Self.makeResponse(url: request.url!, statusCode: 200), json)

            case "/api/auth/refresh":
                let sem = DispatchSemaphore(value: 0)
                Task {
                    await counts.incrementRefresh()
                    sem.signal()
                }
                sem.wait()

                let json = """
                { "accessToken": "fresh-acc", "refreshToken": "ref-2", "expiresIn": 900 }
                """.data(using: .utf8)!
                return (Self.makeResponse(url: request.url!, statusCode: 200), json)

            default:
                XCTFail("Unexpected path: \(request.url?.path ?? "nil")")
                throw URLError(.badURL)
            }
        }

        async let first = repo.currentUser()
        async let second = repo.currentUser()
        let (user1, user2) = try await (first, second)

        let finalRefreshCalls = await counts.refresh

        XCTAssertEqual(user1.id, 1)
        XCTAssertEqual(user2.id, 1)
        XCTAssertEqual(finalRefreshCalls, 1)
    }

    func testRefreshFailureClearsSession() async throws {
        let store = InMemoryTokenStore(
            initialSession: AuthSession(accessToken: "expired-acc", refreshToken: "revoked-ref", expiresIn: 900)
        )
        let repo = try makeRepository(tokenStore: store)

        MockURLProtocol.handler = { request in
            switch request.url?.path {
            case "/api/auth/me":
                return (Self.makeResponse(url: request.url!, statusCode: 401), Data())
            case "/api/auth/refresh":
                return (Self.makeResponse(url: request.url!, statusCode: 401), Data())
            default:
                XCTFail("Unexpected path: \(request.url?.path ?? "nil")")
                throw URLError(.badURL)
            }
        }

        do {
            _ = try await repo.currentUser()
            XCTFail("Expected AuthError.unauthorized")
        } catch let error as AuthError {
            XCTAssertEqual(error, .unauthorized)
        }

        let saved = try await store.loadSession()
        let clearCalls = await store.clearCallCount

        XCTAssertNil(saved)
        XCTAssertEqual(clearCalls, 1)
    }

    func testLogoutCallsEndpointAndClearsSessionEvenIfServerFails() async throws {
        let store = InMemoryTokenStore(
            initialSession: AuthSession(accessToken: "acc-1", refreshToken: "ref-1", expiresIn: 900)
        )
        let repo = try makeRepository(tokenStore: store)

        MockURLProtocol.handler = { request in
            XCTAssertEqual(request.url?.path, "/api/auth/logout")
            return (Self.makeResponse(url: request.url!, statusCode: 500), Data())
        }

        try await repo.logout()
        let saved = try await store.loadSession()
        let clearCalls = await store.clearCallCount

        XCTAssertNil(saved)
        XCTAssertEqual(clearCalls, 1)
    }

    func testAPIClientRejectsInsecureHTTPScheme() {
        XCTAssertThrowsError(try APIClient(baseURL: URL(string: "http://hamric.co/api")!))
    }
}

private final class LockedInt: @unchecked Sendable {
    private let lock = NSLock()
    private nonisolated(unsafe) var value = 0

    func get() -> Int {
        lock.withLock { value }
    }

    func set(_ newValue: Int) {
        lock.withLock { value = newValue }
    }
}
