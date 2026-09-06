import AVFoundation
import Foundation

@MainActor
final class GameAudio {
    static let shared = GameAudio()
    var isEnabled = true
    private var voices: [AVAudioPlayer] = []
    private var lastWater = Date.distantPast
    func play(_ name: String) {
        guard isEnabled, !CommandLine.arguments.contains("--snapshot") else { return }
        if name == "water" {
            guard Date().timeIntervalSince(lastWater) > 0.09 else { return }
            lastWater = Date()
        }
        guard let url = AppResources.bundle.url(forResource: "sfx_" + name, withExtension: "wav"),
              let voice = try? AVAudioPlayer(contentsOf: url) else { return }
        // Bound simultaneous one-shots so rapid clicks cannot accumulate players.
        voices.removeAll { !$0.isPlaying }
        if voices.count >= 4 { voices.removeFirst().stop() }
        voice.volume = 0.22
        voices.append(voice)
        voice.play()
    }
}
