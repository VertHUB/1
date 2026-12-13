// SPDX-License-Identifier: GPL-3.0-only
// Part of an unofficial iOS port of Orpheon/Myspoti: https://github.com/kota-zo/myspoti
import SwiftUI

struct MiniPlayer: View {
    @EnvironmentObject var player: Player
    @State private var open = false

    var body: some View {
        if let t = player.current {
            HStack {
                Button { open = true } label: {
                    HStack {
                        Cover(url: t.artwork, size: 40)
                        VStack(alignment: .leading) {
                            Text(t.title).lineLimit(1)
                            Text(t.artist).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                        Spacer()
                    }
                }
                .buttonStyle(.plain)
                Button { player.toggle() } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill").font(.title2)
                }
            }
            .padding(10)
            .background(.ultraThinMaterial)
            .sheet(isPresented: $open) { NowPlaying() }
        }
    }
}

struct NowPlaying: View {
    @EnvironmentObject var player: Player
    @State private var lines: [LyricLine] = []
    @State private var status = "Looking for lyrics…"

    private var activeLine: Int? {
        lines.last { line in line.time.map { $0 <= player.time } ?? false }?.id
    }

    var body: some View {
        VStack(spacing: 16) {
            if let t = player.current {
                Cover(url: t.artwork, size: 220).padding(.top, 24)
                Text(t.title).font(.title2.bold()).multilineTextAlignment(.center)
                Text(t.artist).foregroundStyle(.secondary)
                if !t.isLive {
                    let length = max(t.isPreview ? 30 : t.duration, 1)
                    Slider(value: Binding(get: { min(player.time, length) }, set: { player.seek($0) }),
                           in: 0...length)
                }
                HStack(spacing: 36) {
                    Button { player.shuffle.toggle() } label: {
                        Image(systemName: "shuffle").opacity(player.shuffle ? 1 : 0.35)
                    }
                    Button { player.previous() } label: { Image(systemName: "backward.fill") }
                    Button { player.toggle() } label: {
                        Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 60))
                    }
                    Button { player.next() } label: { Image(systemName: "forward.fill") }
                }
                .font(.title2)
                if !t.isLive { lyrics }
            }
            Spacer(minLength: 0)
        }
        .padding()
        .task(id: player.current?.id) {
            lines = []
            status = "Looking for lyrics…"
            guard let t = player.current, !t.isLive else { return }
            lines = (try? await Lyrics.fetch(for: t)) ?? []
            status = "No lyrics found."
        }
    }

    private var lyrics: some View {
        ScrollViewReader { proxy in
            ScrollView {
                if lines.isEmpty { Text(status).foregroundStyle(.secondary) }
                LazyVStack(spacing: 8) {
                    ForEach(lines) { line in
                        Text(line.text)
                            .font(.title3)
                            .opacity(line.time == nil || line.id == activeLine ? 1 : 0.35)
                            .id(line.id)
                    }
                }
            }
            .onChange(of: activeLine) { _, new in
                if let new { withAnimation { proxy.scrollTo(new, anchor: .center) } }
            }
        }
    }
}
