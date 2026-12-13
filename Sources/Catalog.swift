// SPDX-License-Identifier: GPL-3.0-only
// Follows catalog/Deezer.kt of Orpheon/Myspoti: https://github.com/kota-zo/myspoti
import Foundation

struct DZList<T: Decodable>: Decodable { let data: [T] }
struct DZArtist: Decodable, Identifiable, Hashable {
    let id: Int
    let name: String
    let picture_medium: String?
}
struct DZAlbum: Decodable, Identifiable, Hashable {
    let id: Int
    let title: String
    let cover_medium: String?
    let cover_big: String?
}
struct DZTrack: Decodable {
    let id: Int
    let title: String
    let duration: Int
    let preview: String?
    let artist: DZArtist
    let album: DZAlbum?

    func track(album fallback: DZAlbum? = nil) -> Track {
        let a = album ?? fallback
        return Track(id: "deezer:\(id)", title: title, artist: artist.name, album: a?.title ?? "",
                     artwork: (a?.cover_big ?? a?.cover_medium).flatMap { URL(string: $0) },
                     url: preview.flatMap { URL(string: $0) }, duration: Double(duration), isPreview: true)
    }
}

enum Catalog {
    private static func get<T: Decodable>(_ path: String, _ query: [String: String] = [:]) async throws -> T {
        var parts = URLComponents(string: "https://api.deezer.com" + path)!
        if !query.isEmpty { parts.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) } }
        let (data, _) = try await URLSession.shared.data(from: parts.url!)
        return try JSONDecoder().decode(T.self, from: data)
    }

    static func tracks(_ q: String) async throws -> [Track] {
        let r: DZList<DZTrack> = try await get("/search", ["q": q, "limit": "25"])
        return r.data.map { $0.track() }
    }
    static func albums(_ q: String) async throws -> [DZAlbum] {
        let r: DZList<DZAlbum> = try await get("/search/album", ["q": q, "limit": "10"])
        return r.data
    }
    static func artists(_ q: String) async throws -> [DZArtist] {
        let r: DZList<DZArtist> = try await get("/search/artist", ["q": q, "limit": "5"])
        return r.data
    }
    static func albumTracks(_ album: DZAlbum) async throws -> [Track] {
        let r: DZList<DZTrack> = try await get("/album/\(album.id)/tracks", ["limit": "100"])
        return r.data.map { $0.track(album: album) }
    }
    static func topTracks(_ artist: DZArtist) async throws -> [Track] {
        let r: DZList<DZTrack> = try await get("/artist/\(artist.id)/top", ["limit": "10"])
        return r.data.map { $0.track() }
    }
    static func discography(_ artist: DZArtist) async throws -> [DZAlbum] {
        let r: DZList<DZAlbum> = try await get("/artist/\(artist.id)/albums", ["limit": "50"])
        return r.data
    }
}
