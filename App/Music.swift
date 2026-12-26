import AVFoundation

/// The ballet music in Artwork/Music. Artwork/Music/CREDITS.md says where each recording is from.
struct Tune: Identifiable, Equatable {
    /// The file’s name.
    let id: String
    let title: String
    let ballet: String
    let composer: String
    let credit: String

    /// Only the ones that came with the app.
    static let all: [Tune] = {
        guard let url = Bundle.main.url(forResource: "tunes", withExtension: "json", subdirectory: "Artwork/Music"), let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([Tune].self, from: data) else { return [] }
        return list.filter { $0.url != nil }
    }()
    var url: URL? { Bundle.main.url(forResource: id, withExtension: "m4a", subdirectory: "Artwork/Music") }
}

extension Tune: Codable {}

/// Plays one tune over and over, or all of them in turn.
@MainActor final class MusicBox: NSObject, ObservableObject, AVAudioPlayerDelegate {
    static let shared = MusicBox()
    @Published private(set) var playing: Tune?
    private var player: AVAudioPlayer?
    private var only: String?
    private var on = false

    /// `only` is the tune to repeat. Nil plays them all.
    func set(on: Bool, only: String?) {
        let known = Tune.all.contains { $0.id == only } ? only : nil
        let change = known != self.only
        (self.on, self.only) = (on, known)
        guard on else { player?.pause(); return }
        if let known, change || player == nil, playing?.id != known { load(Tune.all.first { $0.id == known }) }
        else if player == nil { load(Tune.all.randomElement()) }
        player?.numberOfLoops = known == nil ? 0 : -1
        player?.play()
    }
    func skip() {
        guard let playing, let n = Tune.all.firstIndex(of: playing) else { return }
        load(Tune.all[(n + 1) % Tune.all.count])
        if on { player?.play() }
    }
    private func load(_ tune: Tune?) {
        guard let tune, let url = tune.url else { return }
        player = try? AVAudioPlayer(contentsOf: url)
        player?.delegate = self
        player?.volume = 0.7
        player?.numberOfLoops = only == nil ? 0 : -1
        playing = tune
    }
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.skip() }
    }
}
