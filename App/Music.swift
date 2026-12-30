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
    /// How loud, from 0 to 1. Kept on this phone, not in the save.
    static let volumeSetting = "musicVolume", usualVolume = 0.7
    @Published private(set) var playing: Tune?
    private var player: AVAudioPlayer?
    private var only: String?
    private var on = false

    /// `only` is the tune to repeat. Nil plays them all.
    func set(on: Bool, only: String?) {
        let known = Tune.all.contains { $0.id == only } ? only : nil
        (self.on, self.only) = (on, known)
        guard on else { player?.pause(); return }
        if let known, playing?.id != known { load(Tune.all.first { $0.id == known }) }
        else if player == nil { load(Tune.all.randomElement()) }
        player?.numberOfLoops = known == nil ? 0 : -1
        player?.play()
    }
    func matchVolume() { player?.volume = Float(UserDefaults.standard.object(forKey: MusicBox.volumeSetting) as? Double ?? MusicBox.usualVolume) }
    func skip() {
        guard let playing, let n = Tune.all.firstIndex(of: playing) else { return }
        load(Tune.all[(n + 1) % Tune.all.count])
        if on { player?.play() }
    }
    private func load(_ tune: Tune?) {
        guard let tune, let url = tune.url else { return }
        player = try? AVAudioPlayer(contentsOf: url)
        player?.delegate = self
        matchVolume()
        player?.numberOfLoops = only == nil ? 0 : -1
        playing = tune
    }
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.skip() }
    }
}

/// Rain or a fire while a timer runs. Artwork/Sounds/CREDITS.md says where each recording is from.
@MainActor final class Backdrop {
    static let shared = Backdrop()
    static let volumeSetting = "soundVolume", usualVolume = 0.8
    private var volume: Float { Float(UserDefaults.standard.object(forKey: Backdrop.volumeSetting) as? Double ?? Backdrop.usualVolume) }
    /// The raw value is the file’s name.
    enum Sound: String, CaseIterable {
        case rain, fireplace
        var title: String { self == .rain ? "Rain" : "Fireplace" }
    }
    static let credits = "Rain by alex36917, edited by Porrumentzio, CC BY. Fireplace by ezwa, public domain."
    private var player: AVAudioPlayer?
    private var sound: Sound?
    private var running = false
    private var sampling: Task<Void, Never>?

    func set(_ name: String?, running: Bool) {
        let wanted = name.flatMap { Sound(rawValue: $0) }
        self.running = running
        if wanted != sound {
            player?.stop()
            sound = wanted
            player = wanted.flatMap { Bundle.main.url(forResource: $0.rawValue, withExtension: "caf", subdirectory: "Artwork/Sounds") }
                .flatMap { try? AVAudioPlayer(contentsOf: $0) }
            player?.numberOfLoops = -1
            player?.volume = 0
        }
        update()
    }
    /// A few seconds of it, to choose by.
    func sample() {
        sampling?.cancel()
        sampling = Task {
            try? await Task.sleep(for: .seconds(6))
            guard !Task.isCancelled else { return }
            sampling = nil
            update()
        }
        update()
    }
    private func update() {
        guard let player else { return }
        if running || sampling != nil {
            player.play()
            player.setVolume(volume, fadeDuration: player.volume == 0 ? 1 : 0.1)
        } else if player.isPlaying {
            player.setVolume(0, fadeDuration: 1)
            Task {
                try? await Task.sleep(for: .seconds(1.1))
                if !self.running && self.sampling == nil { self.player?.pause() }
            }
        }
    }
}
