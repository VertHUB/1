// SPDX-License-Identifier: GPL-3.0-only
// Part of an unofficial iOS port of Orpheon/Myspoti: https://github.com/kota-zo/myspoti
import AVFoundation
import Combine
import MediaPlayer

@MainActor
final class Player: ObservableObject {
    @Published private(set) var current: Track?
    @Published private(set) var isPlaying = false
    @Published private(set) var time: Double = 0
    @Published var shuffle = false { didSet { reorder() } }

    private let av = AVPlayer()
    private var queue: [Track] = []
    private var original: [Track] = []
    private var index = 0
    private var status: NSKeyValueObservation?
    private var ticker: Any?

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        ticker = av.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.25, preferredTimescale: 600), queue: .main) { [weak self] t in
            MainActor.assumeIsolated { self?.time = t.seconds }
        }
        status = av.observe(\.timeControlStatus) { [weak self] player, _ in
            let playing = player.timeControlStatus != .paused
            Task { @MainActor in
                self?.isPlaying = playing
                self?.publishNowPlaying()
            }
        }
        NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.next() }
        }
        let remote = MPRemoteCommandCenter.shared()
        remote.playCommand.addTarget { [weak self] _ in Task { @MainActor in self?.resume() }; return .success }
        remote.pauseCommand.addTarget { [weak self] _ in Task { @MainActor in self?.av.pause() }; return .success }
        remote.togglePlayPauseCommand.addTarget { [weak self] _ in Task { @MainActor in self?.toggle() }; return .success }
        remote.nextTrackCommand.addTarget { [weak self] _ in Task { @MainActor in self?.next() }; return .success }
        remote.previousTrackCommand.addTarget { [weak self] _ in Task { @MainActor in self?.previous() }; return .success }
    }

    func play(_ list: [Track], at start: Int) {
        guard list.indices.contains(start) else { return }
        original = list
        queue = list
        index = start
        if shuffle { reorder(first: list[start]) }
        load()
    }

    func toggle() { if isPlaying { av.pause() } else { resume() } }
    func resume() {
        try? AVAudioSession.sharedInstance().setActive(true)
        av.play()
    }
    func next() {
        guard index + 1 < queue.count else { av.pause(); return }
        index += 1
        load()
    }
    func previous() {
        if time > 3 || index == 0 { seek(0) } else { index -= 1; load() }
    }
    func seek(_ seconds: Double) {
        av.seek(to: CMTime(seconds: seconds, preferredTimescale: 600)) { [weak self] _ in
            Task { @MainActor in
                self?.time = seconds
                self?.publishNowPlaying()
            }
        }
    }

    /// Shuffle plays every song once: the current one first, then the rest mixed.
    private func reorder(first: Track? = nil) {
        guard let now = first ?? current, !queue.isEmpty else { return }
        if shuffle {
            var rest = original
            if let i = rest.firstIndex(of: now) { rest.remove(at: i) }
            queue = [now] + rest.shuffled()
            index = 0
        } else {
            queue = original
            index = original.firstIndex(of: now) ?? 0
        }
    }

    private func load() {
        let track = queue[index]
        current = track
        time = 0
        guard let url = track.url else { next(); return }
        av.replaceCurrentItem(with: AVPlayerItem(url: url))
        resume()
        publishNowPlaying()
    }

    private func publishNowPlaying() {
        guard let t = current else { return }
        let length = t.isPreview ? 30 : t.duration
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: t.title,
            MPMediaItemPropertyArtist: t.artist,
            MPMediaItemPropertyPlaybackDuration: length,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: time,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
            MPNowPlayingInfoPropertyIsLiveStream: t.isLive,
        ]
    }
}
