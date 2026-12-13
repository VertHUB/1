// SPDX-License-Identifier: GPL-3.0-only
// Part of an unofficial iOS port of Orpheon/Myspoti: https://github.com/kota-zo/myspoti
import SwiftUI

@main
struct OrpheonApp: App {
    @StateObject private var player = Player()
    @StateObject private var library = LocalLibrary()
    @StateObject private var favorites = Favorites()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(player)
                .environmentObject(library)
                .environmentObject(favorites)
                .task { await library.scan() }
        }
    }
}

struct RootView: View {
    var body: some View {
        TabView {
            tab(SearchView()).tabItem { Label("Search", systemImage: "magnifyingglass") }
            tab(RadioView()).tabItem { Label("Radio", systemImage: "dot.radiowaves.left.and.right") }
            tab(FilesView()).tabItem { Label("My Music", systemImage: "music.note.list") }
        }
    }

    private func tab<V: View>(_ view: V) -> some View {
        NavigationStack { view }
            .safeAreaInset(edge: .bottom, spacing: 0) { MiniPlayer() }
    }
}
