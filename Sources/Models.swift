// SPDX-License-Identifier: GPL-3.0-only
// Unofficial iOS port based on Orpheon/Myspoti: https://github.com/kota-zo/myspoti
import Foundation

struct Track: Identifiable, Hashable {
    let id: String
    var title: String
    var artist: String
    var album: String
    var artwork: URL?
    var url: URL?
    var duration: Double
    var isLive = false
    var isPreview = false
}

struct Station: Identifiable, Hashable, Codable {
    let stationuuid: String
    let name: String
    let url_resolved: String
    let favicon: String
    let country: String
    var id: String { stationuuid }

    var track: Track {
        Track(id: "radio:" + stationuuid, title: name, artist: country, album: "Live Radio",
              artwork: URL(string: favicon), url: URL(string: url_resolved), duration: 0, isLive: true)
    }
}
