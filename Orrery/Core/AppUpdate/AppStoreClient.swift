//
//  AppStoreClient.swift
//  Orrery
//
//  Reads Orrery's public App Store listing through Apple's lookup API. The only thing
//  sent is the bundle identifier.
//

import Foundation

/// The parts of an App Store listing the update check uses.
nonisolated struct AppStoreListing: Decodable, Equatable, Sendable {
    let version: String
    let trackId: Int
    let releaseNotes: String?
    /// The iOS minimum for a listing shared by iOS and macOS.
    let minimumOsVersion: String?
}

nonisolated struct AppStoreClient: Sendable {
    typealias Fetch = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    private let fetch: Fetch

    init(fetch: @escaping Fetch = { try await URLSession.shared.data(for: $0) }) {
        self.fetch = fetch
    }

    /// `nil` when the App Store has no listing for `bundleID`. No country is given, so the
    /// US store is searched; the app is expected to be available in every region.
    func lookup(bundleID: String) async throws -> AppStoreListing? {
        var components = URLComponents(string: "https://itunes.apple.com/lookup")
        components?.queryItems = [URLQueryItem(name: "bundleId", value: bundleID)]
        guard let url = components?.url else { throw URLError(.badURL) }

        // A cached response would hide a release for as long as the cache lasts.
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        let (data, response) = try await fetch(request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }

        struct Response: Decodable {
            let results: [AppStoreListing]
        }
        return try JSONDecoder().decode(Response.self, from: data).results.first
    }
}

#if DEBUG
extension AppStoreClient {
    /// Stands in for the App Store so the update prompt can be exercised: after `delay`
    /// seconds, reports a version newer than any real one.
    static func simulatingUpdate(after delay: Double) -> AppStoreClient {
        AppStoreClient { request in
            try await Task.sleep(for: .seconds(delay))
            let json = """
            {"resultCount": 1, "results": [{
                "version": "9999.0",
                "trackId": 1,
                "releaseNotes": "• A simulated release, for testing the update prompt.\\n• Longer notes scroll.\\n• Planets move as before.\\n• So does the Moon."
            }]}
            """
            guard let url = request.url,
                  let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil) else {
                throw URLError(.badURL)
            }
            return (Data(json.utf8), response)
        }
    }
}
#endif
