// SPDX-License-Identifier: GPL-3.0-only
// Part of an unofficial iOS port of Orpheon/Myspoti: https://github.com/kota-zo/myspoti
import SwiftUI
import UniformTypeIdentifiers

struct Cover: View {
    let url: URL?
    let size: CGFloat
    var body: some View {
        AsyncImage(url: url) { $0.resizable().scaledToFill() } placeholder: {
            ZStack { Color.gray.opacity(0.25); Image(systemName: "music.note") }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size / 10))
    }
}

struct TrackRows: View {
    let tracks: [Track]
    @EnvironmentObject var player: Player
    @EnvironmentObject var library: LocalLibrary

    var body: some View {
        ForEach(Array(tracks.enumerated()), id: \.element.id) { i, t in
            Button {
                player.play(tracks.map { library.match($0) }, at: i)
            } label: {
                HStack {
                    Cover(url: t.artwork, size: 44)
                    VStack(alignment: .leading) {
                        Text(t.title).lineLimit(1)
                        Text(library.match(t).isPreview ? "\(t.artist) · 30 s preview" : t.artist)
                            .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }
}

struct AlbumRows: View {
    let albums: [DZAlbum]
    var body: some View {
        ForEach(albums) { album in
            NavigationLink {
                AlbumView(album: album)
            } label: {
                HStack {
                    Cover(url: album.cover_medium.flatMap { URL(string: $0) }, size: 44)
                    Text(album.title).lineLimit(2)
                }
            }
        }
    }
}

struct SearchView: View {
    @State private var query = ""
    @State private var tracks: [Track] = []
    @State private var albums: [DZAlbum] = []
    @State private var artists: [DZArtist] = []
    @State private var message = "Search for a song, album or artist."

    var body: some View {
        List {
            if tracks.isEmpty && albums.isEmpty && artists.isEmpty {
                Text(message).foregroundStyle(.secondary)
            }
            if !artists.isEmpty {
                Section("Artists") {
                    ForEach(artists) { a in NavigationLink(a.name) { ArtistView(artist: a) } }
                }
            }
            if !tracks.isEmpty { Section("Songs") { TrackRows(tracks: tracks) } }
            if !albums.isEmpty { Section("Albums") { AlbumRows(albums: albums) } }
        }
        .navigationTitle("Search")
        .searchable(text: $query)
        .task(id: query) {
            guard !query.isEmpty else { return }
            do {
                // Waits for a pause in typing; a new letter cancels this task.
                try await Task.sleep(for: .milliseconds(400))
                async let t = Catalog.tracks(query)
                async let al = Catalog.albums(query)
                async let ar = Catalog.artists(query)
                (tracks, albums, artists) = try await (t, al, ar)
                message = "Nothing found."
            } catch {
                if !Task.isCancelled { message = "Search failed. Check your connection." }
            }
        }
    }
}

struct AlbumView: View {
    let album: DZAlbum
    @State private var tracks: [Track] = []
    var body: some View {
        List { TrackRows(tracks: tracks) }
            .navigationTitle(album.title)
            .task { tracks = (try? await Catalog.albumTracks(album)) ?? [] }
    }
}

struct ArtistView: View {
    let artist: DZArtist
    @State private var tracks: [Track] = []
    @State private var albums: [DZAlbum] = []
    var body: some View {
        List {
            Section("Top songs") { TrackRows(tracks: tracks) }
            Section("Albums") { AlbumRows(albums: albums) }
        }
        .navigationTitle(artist.name)
        .task {
            tracks = (try? await Catalog.topTracks(artist)) ?? []
            albums = (try? await Catalog.discography(artist)) ?? []
        }
    }
}

struct RadioView: View {
    @EnvironmentObject var player: Player
    @EnvironmentObject var favorites: Favorites
    @State private var query = ""
    @State private var stations: [Station] = []
    @State private var failed = false

    var body: some View {
        List {
            if !favorites.stations.isEmpty && query.isEmpty {
                Section("Favorites") { ForEach(favorites.stations) { row($0) } }
            }
            Section(query.isEmpty ? "Popular" : "Results") {
                if failed { Text("The radio directory did not answer.").foregroundStyle(.secondary) }
                ForEach(stations) { row($0) }
            }
        }
        .navigationTitle("Live Radio")
        .searchable(text: $query)
        .task(id: query) {
            do {
                try await Task.sleep(for: .milliseconds(400))
                stations = try await RadioAPI.search(query)
                failed = false
            } catch {
                if !Task.isCancelled { failed = true }
            }
        }
    }

    private func row(_ s: Station) -> some View {
        HStack {
            Button { player.play([s.track], at: 0) } label: {
                HStack {
                    Cover(url: URL(string: s.favicon), size: 40)
                    VStack(alignment: .leading) {
                        Text(s.name).lineLimit(1)
                        Text(s.country).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
            }
            .buttonStyle(.plain)
            Button { favorites.toggle(s) } label: {
                Image(systemName: favorites.contains(s) ? "heart.fill" : "heart")
            }
            .buttonStyle(.borderless)
        }
    }
}

struct FilesView: View {
    @EnvironmentObject var library: LocalLibrary
    @State private var importing = false

    var body: some View {
        List {
            if library.tracks.isEmpty {
                Text("Press + to add audio files from the Files app.").foregroundStyle(.secondary)
            }
            TrackRows(tracks: library.tracks)
        }
        .navigationTitle("My Music")
        .toolbar { Button { importing = true } label: { Image(systemName: "plus") } }
        .refreshable { await library.scan() }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.audio], allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { Task { await library.add(urls) } }
        }
    }
}
