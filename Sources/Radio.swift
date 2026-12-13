// SPDX-License-Identifier: GPL-3.0-only
// Follows radio/RadioBrowserApi.kt of Orpheon/Myspoti: https://github.com/kota-zo/myspoti
import Foundation
import Combine

enum RadioAPI {
    private static let hosts = ["de1", "nl1", "at1"].map { "https://\($0).api.radio-browser.info" }

    /// Most voted stations, or those matching a name. Only https streams, as in the original.
    static func search(_ name: String) async throws -> [Station] {
        var failure: Error = URLError(.cannotConnectToHost)
        for host in hosts.shuffled() {
            var parts = URLComponents(string: host + "/json/stations/search")!
            parts.queryItems = [
                URLQueryItem(name: "hidebroken", value: "true"),
                URLQueryItem(name: "limit", value: "80"),
                URLQueryItem(name: "order", value: "votes"),
                URLQueryItem(name: "reverse", value: "true"),
            ]
            if !name.isEmpty { parts.queryItems?.append(URLQueryItem(name: "name", value: name)) }
            var request = URLRequest(url: parts.url!, timeoutInterval: 12)
            request.setValue("OrpheonIOS/0.1 (+https://github.com/kota-zo/myspoti)", forHTTPHeaderField: "User-Agent")
            do {
                let (data, _) = try await URLSession.shared.data(for: request)
                let all = try JSONDecoder().decode([Station].self, from: data)
                return Array(all.filter { $0.url_resolved.lowercased().hasPrefix("https://") }.prefix(40))
            } catch {
                failure = error
            }
        }
        throw failure
    }
}

@MainActor
final class Favorites: ObservableObject {
    @Published private(set) var stations: [Station] = []
    private let key = "radioFavorites"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode([Station].self, from: data) {
            stations = saved
        }
    }

    func contains(_ s: Station) -> Bool { stations.contains { $0.id == s.id } }

    func toggle(_ s: Station) {
        if contains(s) { stations.removeAll { $0.id == s.id } } else { stations.append(s) }
        UserDefaults.standard.set(try? JSONEncoder().encode(stations), forKey: key)
    }
}
