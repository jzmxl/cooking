import AVKit
import RecipeEngine
import SwiftUI

/// Something to show from the video: which file, and which stretch of it.
struct Clip: Identifiable { let id = UUID(); var url: URL, title: String, text: String, range: ClosedRange<Double> }

/// "Show me this bit, 0:14"
struct ShowMe: View {
    var at: Double, go: () -> Void
    var body: some View {
        Button(action: go) {
            Label("Show me this bit, \(clock(Int(at)))", systemImage: "play.rectangle").font(.headline).foregroundStyle(Look.amber).frame(minHeight: 46).contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// Plays one step of the video round and round until you've seen enough.
struct ClipView: View {
    @Environment(\.dismiss) private var dismiss
    var clip: Clip
    @State private var player: AVPlayer?
    @State private var watch: Any?
    @State private var whole = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                VideoPlayer(player: player).clipShape(.rect(cornerRadius: 16)).frame(maxWidth: .infinity, maxHeight: .infinity)
                Text(clip.text).font(.title3.weight(.semibold)).foregroundStyle(Look.text).lineLimit(4)
                Button(whole ? "Back to this step" : "Play on from here") { whole.toggle(); if whole { player?.play() } else { again() } }.buttonStyle(QuietButton())
            }
            .padding(20).background(Look.night.ignoresSafeArea())
            .navigationTitle(clip.title).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .onAppear(perform: start).onDisappear(perform: stop)
    }

    private func start() {
        guard player == nil else { return }
        // Heard even with the ring switch on silent, because you asked for it.
        try? AVAudioSession.sharedInstance().setCategory(.playback); try? AVAudioSession.sharedInstance().setActive(true)
        let p = AVPlayer(url: clip.url)
        watch = p.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.2, preferredTimescale: 600), queue: .main) { t in
            MainActor.assumeIsolated { if !whole, t.seconds >= clip.range.upperBound || p.currentItem.map({ $0.duration.isNumeric && t >= $0.duration - CMTime(seconds: 0.1, preferredTimescale: 600) }) ?? false { again() } }
        }
        player = p; again()
    }
    private func again() {
        player?.seek(to: CMTime(seconds: clip.range.lowerBound, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: CMTime(seconds: 0.3, preferredTimescale: 600))
        player?.play()
    }
    private func stop() {
        player?.pause(); if let watch { player?.removeTimeObserver(watch) }; watch = nil; player = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
