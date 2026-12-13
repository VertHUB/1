// SPDX-License-Identifier: GPL-3.0-only
// Part of an unofficial iOS port of Orpheon/Myspoti: https://github.com/kota-zo/myspoti
import AVFoundation
import Combine

@MainActor
final class LocalLibrary: ObservableObject {
    @Published private(set) var tracks: [Track] = []
    private let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    private let types: Set<String> = ["mp3", "m4a", "aac", "flac", "wav", "aiff", "aif", "caf"]

    func scan() async {
        let files = (FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)?
            .allObjects as? [URL] ?? [])
            .filter { types.contains($0.pathExtension.lowercased()) }
        var found: [Track] = []
        for file in files {
            let asset = AVURLAsset(url: file)
            let meta = (try? await asset.load(.commonMetadata)) ?? []
            let seconds = (try? await asset.load(.duration))?.seconds ?? 0
            func text(_ id: AVMetadataIdentifier) async -> String? {
                guard let item = AVMetadataItem.metadataItems(from: meta, filteredByIdentifier: id).first else { return nil }
                return try? await item.load(.stringValue)
            }
            let title = await text(.commonIdentifierTitle) ?? file.deletingPathExtension().lastPathComponent
            let artist = await text(.commonIdentifierArtist) ?? "Unknown artist"
            let album = await text(.commonIdentifierAlbumName) ?? ""
            found.append(Track(id: "file:" + file.path, title: title, artist: artist, album: album,
                               artwork: nil, url: file, duration: seconds.isFinite ? seconds : 0))
        }
        tracks = found.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    func add(_ picked: [URL]) async {
        for source in picked {
            let scoped = source.startAccessingSecurityScopedResource()
            defer { if scoped { source.stopAccessingSecurityScopedResource() } }
            try? FileManager.default.copyItem(at: source, to: folder.appendingPathComponent(source.lastPathComponent))
        }
        await scan()
    }

    /// The user's own copy of a catalog song, which plays in full instead of the preview.
    func match(_ t: Track) -> Track {
        tracks.first {
            $0.title.caseInsensitiveCompare(t.title) == .orderedSame &&
            $0.artist.caseInsensitiveCompare(t.artist) == .orderedSame
        } ?? t
    }
}
