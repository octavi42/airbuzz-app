import AVFAudio

/// iOS suspends a locked or backgrounded app, so a sleeping timer never wakes.
/// Playing silence keeps the app running until the countdown ends.
@MainActor
final class KeepAlive {
    static let shared = KeepAlive()
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var wired = false

    private init() {}

    func start() {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1),
              let silence = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 44_100) else { return }
        silence.frameLength = 44_100
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, options: .mixWithOthers)
            try session.setActive(true)
            if !wired {
                engine.attach(player)
                try engine.connectNode(player, to: engine.mainMixerNode, format: format)
                wired = true
            }
            try engine.start()
            player.scheduleBuffer(silence, at: nil, options: .loops)
            try player.playAudio()
        } catch {
            AirLink.shared.log("Timer cannot stay awake in the background: \(error.localizedDescription)")
        }
    }

    func stop() {
        guard wired else { return }
        player.stop()
        engine.stop()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
