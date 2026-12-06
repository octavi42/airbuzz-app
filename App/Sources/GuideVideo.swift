import AVFoundation
import SwiftUI
import UIKit

/// A bundled tutorial clip, looping and silent, inside a phone frame.
struct GuideVideo: View {
    let name: String
    /// Width of the screen inside the frame; the height and corners follow it.
    var width: CGFloat = 196

    private var scale: CGFloat { width / 196 }

    private var url: URL? { Bundle.main.url(forResource: name, withExtension: "mp4") }

    var body: some View {
        ZStack {
            if let url {
                LoopingPlayer(url: url)
            } else {
                Image(systemName: "play.rectangle")
                    .font(.largeTitle)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(width: width, height: 424 * scale)
        .background(Color(white: 0.96))
        .clipShape(.rect(cornerRadius: 34 * scale, style: .continuous))
        .padding(7 * scale)
        .background(Color.ink, in: .rect(cornerRadius: 41 * scale, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 18, y: 10)
        .accessibilityLabel("Video showing the steps in Shortcuts")
    }
}

private struct LoopingPlayer: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        view.play(url)
        return view
    }

    func updateUIView(_ view: PlayerView, context: Context) {}

    static func dismantleUIView(_ view: PlayerView, coordinator: ()) { view.stop() }
}

final class PlayerView: UIView {
    override static var layerClass: AnyClass { AVPlayerLayer.self }
    private var looper: AVPlayerLooper?
    private var player: AVQueuePlayer?

    func play(_ url: URL) {
        let player = AVQueuePlayer()
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
        let layer = self.layer as! AVPlayerLayer
        layer.player = player
        layer.videoGravity = .resizeAspectFill
        self.player = player
        player.play()
    }

    func stop() {
        player?.pause()
        looper = nil
        player = nil
    }
}
