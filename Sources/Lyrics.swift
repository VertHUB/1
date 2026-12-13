// SPDX-License-Identifier: GPL-3.0-only
// Follows catalog/LrcLib.kt of Orpheon/Myspoti: https://github.com/kota-zo/myspoti
import Foundation

struct LyricLine: Identifiable {
    let id: Int
    let time: Double?
    let text: String
}

enum Lyrics {
    private struct Entry: Decodable {
        let duration: Double?
        let syncedLyrics: String?
        let plainLyrics: String?
    }

    static func fetch(for track: Track) async throws -> [LyricLine] {
        var parts = URLComponents(string: "https://lrclib.net/api/search")!
        parts.queryItems = [URLQueryItem(name: "track_name", value: track.title),
                            URLQueryItem(name: "artist_name", value: track.artist)]
        var request = URLRequest(url: parts.url!)
        request.setValue("OrpheonIOS/0.1 (+https://github.com/kota-zo/myspoti)", forHTTPHeaderField: "User-Agent")
        let (data, _) = try await URLSession.shared.data(for: request)
        let all = try JSONDecoder().decode([Entry].self, from: data)
        // A preview is a 30 s cut from somewhere in the song: timing would not match, so plain words.
        let close = all.filter { abs(($0.duration ?? 0) - track.duration) <= 3 }
        if !track.isPreview, let synced = close.compactMap(\.syncedLyrics).first { return parse(synced) }
        let plain = (close.first ?? all.first)?.plainLyrics ?? ""
        return plain.split(separator: "\n", omittingEmptySubsequences: false).enumerated()
            .map { LyricLine(id: $0.offset, time: nil, text: String($0.element)) }
    }

    /// "[01:23.45] words" lines.
    static func parse(_ lrc: String) -> [LyricLine] {
        var out: [LyricLine] = []
        for line in lrc.split(separator: "\n") {
            guard line.hasPrefix("["), let end = line.firstIndex(of: "]") else { continue }
            let stamp = line[line.index(after: line.startIndex)..<end].split(separator: ":")
            guard stamp.count == 2, let m = Double(stamp[0]), let s = Double(stamp[1]) else { continue }
            let text = line[line.index(after: end)...].trimmingCharacters(in: .whitespaces)
            out.append(LyricLine(id: out.count, time: m * 60 + s, text: text))
        }
        return out
    }
}
