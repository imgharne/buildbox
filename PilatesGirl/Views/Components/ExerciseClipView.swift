import SwiftUI
import AVFoundation
import UIKit

/// Plays the move's bundled demo clip (Resources/Clips/<exercise id>.mp4) on a silent loop.
/// Falls back to the animated PoseFigure when a move has no clip.
struct ExerciseDemoView: View {
    let exercise: Exercise
    var paused = false
    var color: Color = Theme.deepRose

    var body: some View {
        if let url = Bundle.main.url(forResource: exercise.id, withExtension: "mp4") {
            LoopingVideo(url: url, paused: paused).id(exercise.id)
        } else {
            PoseFigure(motion: MotionLibrary.motion(for: exercise), paused: paused, color: color)
        }
    }
}

private struct LoopingVideo: UIViewRepresentable {
    let url: URL
    let paused: Bool

    func makeUIView(context: Context) -> PlayerView {
        let v = PlayerView()
        let item = AVPlayerItem(url: url)
        let player = AVQueuePlayer()
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        v.looper = AVPlayerLooper(player: player, templateItem: item)
        v.playerLayer.player = player
        v.playerLayer.videoGravity = .resizeAspectFill
        player.play()
        return v
    }

    func updateUIView(_ v: PlayerView, context: Context) {
        if paused { v.playerLayer.player?.pause() } else { v.playerLayer.player?.play() }
    }

    final class PlayerView: UIView {
        var looper: AVPlayerLooper?
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }
}
