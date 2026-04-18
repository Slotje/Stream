import Foundation
import UIKit

/// Minimalistische Jellyfin REST-client voor de features die Stream gebruikt:
/// server-info, login, libraries bladeren en stream-URL's bouwen voor Chromecast.
struct JellyfinClient {
    let serverURL: URL
    let token: String?
    let userId: String?

    private static let clientName = "Stream"
    private static let clientVersion = "0.1.0"

    init(serverURL: URL, token: String? = nil, userId: String? = nil) {
        self.serverURL = serverURL
        self.token = token
        self.userId = userId
    }

    // MARK: - Public API

    func publicInfo() async throws -> PublicSystemInfo {
        try await get("/System/Info/Public")
    }

    func authenticate(username: String, password: String) async throws -> AuthenticationResult {
        let body = ["Username": username, "Pw": password]
        return try await post("/Users/AuthenticateByName", body: body)
    }

    func userViews() async throws -> ItemsResult {
        guard let userId else { throw ClientError.notAuthenticated }
        return try await get("/Users/\(userId)/Views")
    }

    /// Bladert door een library (ParentId) of over alle items als parentId == nil.
    func items(
        parentId: String? = nil,
        types: [String] = ["Movie", "Series"],
        recursive: Bool = true,
        limit: Int = 200
    ) async throws -> ItemsResult {
        guard let userId else { throw ClientError.notAuthenticated }
        var query: [URLQueryItem] = [
            .init(name: "IncludeItemTypes", value: types.joined(separator: ",")),
            .init(name: "Recursive", value: recursive ? "true" : "false"),
            .init(name: "Limit", value: "\(limit)"),
            .init(name: "SortBy", value: "SortName"),
            .init(name: "SortOrder", value: "Ascending"),
            .init(name: "Fields", value: "Overview,PrimaryImageAspectRatio,MediaSources")
        ]
        if let parentId {
            query.append(.init(name: "ParentId", value: parentId))
        }
        return try await get("/Users/\(userId)/Items", query: query)
    }

    func seasons(seriesId: String) async throws -> ItemsResult {
        guard let userId else { throw ClientError.notAuthenticated }
        return try await get("/Shows/\(seriesId)/Seasons", query: [
            .init(name: "UserId", value: userId),
            .init(name: "Fields", value: "Overview")
        ])
    }

    func episodes(seriesId: String, seasonId: String) async throws -> ItemsResult {
        guard let userId else { throw ClientError.notAuthenticated }
        return try await get("/Shows/\(seriesId)/Episodes", query: [
            .init(name: "UserId", value: userId),
            .init(name: "SeasonId", value: seasonId),
            .init(name: "Fields", value: "Overview,MediaSources")
        ])
    }

    // MARK: - URL builders

    func imageURL(itemId: String, tag: String? = nil, maxWidth: Int = 400) -> URL? {
        var components = URLComponents(
            url: serverURL.appendingPathComponent("/Items/\(itemId)/Images/Primary"),
            resolvingAgainstBaseURL: false
        )
        var query: [URLQueryItem] = [.init(name: "maxWidth", value: "\(maxWidth)")]
        if let tag { query.append(.init(name: "tag", value: tag)) }
        components?.queryItems = query
        return components?.url
    }

    /// Bouwt een direct-play URL die de Chromecast zelf kan ophalen. `static=true`
    /// zorgt dat Jellyfin de bronstream doorgeeft zonder transcoding.
    func directStreamURL(itemId: String, container: String = "mp4") -> URL? {
        guard let token else { return nil }
        var components = URLComponents(
            url: serverURL.appendingPathComponent("/Videos/\(itemId)/stream.\(container)"),
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = [
            .init(name: "static", value: "true"),
            .init(name: "api_key", value: token)
        ]
        return components?.url
    }

    /// HLS master playlist met transcoding-fallback — veilig voor Chromecast
    /// wanneer de source-codec niet wordt ondersteund (bv. HEVC 10-bit, DTS).
    func hlsMasterURL(itemId: String) -> URL? {
        guard let token else { return nil }
        var components = URLComponents(
            url: serverURL.appendingPathComponent("/Videos/\(itemId)/master.m3u8"),
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = [
            .init(name: "api_key", value: token),
            .init(name: "VideoCodec", value: "h264"),
            .init(name: "AudioCodec", value: "aac"),
            .init(name: "Container", value: "ts"),
            .init(name: "TranscodingMaxAudioChannels", value: "2")
        ]
        return components?.url
    }

    // MARK: - Networking

    enum ClientError: LocalizedError {
        case invalidResponse
        case httpStatus(Int, String?)
        case notAuthenticated

        var errorDescription: String? {
            switch self {
            case .invalidResponse: return "Ongeldige serverrespons."
            case .httpStatus(let code, let body):
                return "HTTP \(code)\(body.map { " — \($0)" } ?? "")"
            case .notAuthenticated: return "Niet ingelogd."
            }
        }
    }

    private func get<T: Decodable>(_ path: String, query: [URLQueryItem] = []) async throws -> T {
        var request = try makeRequest(path: path, query: query, method: "GET")
        return try await send(&request)
    }

    private func post<T: Decodable>(_ path: String, body: [String: String]) async throws -> T {
        var request = try makeRequest(path: path, method: "POST")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return try await send(&request)
    }

    private func makeRequest(
        path: String,
        query: [URLQueryItem] = [],
        method: String
    ) throws -> URLRequest {
        var components = URLComponents(
            url: serverURL.appendingPathComponent(path),
            resolvingAgainstBaseURL: false
        )
        if !query.isEmpty { components?.queryItems = query }
        guard let url = components?.url else { throw ClientError.invalidResponse }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(authorizationHeader, forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    private func send<T: Decodable>(_ request: inout URLRequest) async throws -> T {
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw ClientError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            throw ClientError.httpStatus(http.statusCode, String(data: data, encoding: .utf8))
        }
        let decoder = JSONDecoder()
        return try decoder.decode(T.self, from: data)
    }

    /// Jellyfin wil een MediaBrowser-header met client-metadata én (na login) de token.
    private var authorizationHeader: String {
        let deviceId = UIDevice.current.identifierForVendor?.uuidString ?? "stream-ios"
        let deviceName = UIDevice.current.name
            .replacingOccurrences(of: "\"", with: "'")
        var fields: [String] = [
            "Client=\"\(Self.clientName)\"",
            "Device=\"\(deviceName)\"",
            "DeviceId=\"\(deviceId)\"",
            "Version=\"\(Self.clientVersion)\""
        ]
        if let token { fields.append("Token=\"\(token)\"") }
        return "MediaBrowser " + fields.joined(separator: ", ")
    }
}

// MARK: - Response types

struct PublicSystemInfo: Decodable {
    let serverName: String?
    let version: String?
    let id: String?

    private enum CodingKeys: String, CodingKey {
        case serverName = "ServerName"
        case version = "Version"
        case id = "Id"
    }
}

struct AuthenticationResult: Decodable {
    let accessToken: String
    let user: User

    struct User: Decodable {
        let id: String
        let name: String
        private enum CodingKeys: String, CodingKey {
            case id = "Id"
            case name = "Name"
        }
    }

    private enum CodingKeys: String, CodingKey {
        case accessToken = "AccessToken"
        case user = "User"
    }
}

struct ItemsResult: Decodable {
    let items: [BaseItem]
    let totalRecordCount: Int?

    private enum CodingKeys: String, CodingKey {
        case items = "Items"
        case totalRecordCount = "TotalRecordCount"
    }
}

struct BaseItem: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let type: String?
    let overview: String?
    let imageTags: [String: String]?
    let productionYear: Int?
    let runTimeTicks: Int64?
    let seriesId: String?
    let seriesName: String?
    let indexNumber: Int?
    let parentIndexNumber: Int?

    var primaryImageTag: String? { imageTags?["Primary"] }

    /// Jellyfin `RunTimeTicks` is 10 000 000 ticks per seconde.
    var runtimeSeconds: TimeInterval? {
        guard let runTimeTicks else { return nil }
        return TimeInterval(runTimeTicks) / 10_000_000
    }

    private enum CodingKeys: String, CodingKey {
        case id = "Id"
        case name = "Name"
        case type = "Type"
        case overview = "Overview"
        case imageTags = "ImageTags"
        case productionYear = "ProductionYear"
        case runTimeTicks = "RunTimeTicks"
        case seriesId = "SeriesId"
        case seriesName = "SeriesName"
        case indexNumber = "IndexNumber"
        case parentIndexNumber = "ParentIndexNumber"
    }
}
