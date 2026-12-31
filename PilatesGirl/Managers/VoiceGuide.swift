import Foundation
import AVFoundation

/// Voice for the workout player.
final class VoiceGuide {
    static let shared = VoiceGuide()
    private let synth = AVSpeechSynthesizer()
    var enabled = true
    func say(_ s: String) {
        guard enabled else { return }
        synth.stopSpeaking(at: .immediate)
        let u = AVSpeechUtterance(string: s)
        u.voice = AVSpeechSynthesisVoice(language: Locale.preferredLanguages.first)
        u.rate = 0.48
        synth.speak(u)
    }
}
