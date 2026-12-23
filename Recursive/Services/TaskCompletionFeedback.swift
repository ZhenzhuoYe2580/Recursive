import AVFoundation
import UIKit

@MainActor
final class TaskCompletionFeedback {
    static let shared = TaskCompletionFeedback()

    private let impact = UIImpactFeedbackGenerator(style: .light)
    private var player: AVAudioPlayer?

    private init() {}

    func prepare() {
        guard player == nil,
              let url = Bundle.main.url(forResource: "task_complete", withExtension: "wav")
        else { return }

        do {
            // Ambient respects silent mode and mixes with other apps' audio.
            try AVAudioSession.sharedInstance().setCategory(.ambient)
            let audio = try AVAudioPlayer(contentsOf: url)
            if audio.prepareToPlay() {
                player = audio
            }
        } catch {
            // Keep haptics available and retry audio on the next completion.
            return
        }
    }

    func play() {
        impact.impactOccurred()
        if player == nil {
            prepare()
        }
        guard let player else { return }
        player.currentTime = 0
        if !player.play() {
            self.player = nil
        }
    }
}
