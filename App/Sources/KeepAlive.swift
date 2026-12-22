import AVFoundation

/// Keeps the app running in the background by playing silence (background mode "audio"), mixed with
/// other audio so music or videos on the phone are not interrupted.
final class KeepAlive {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private(set) var running = false
    private var observers: [NSObjectProtocol] = []

    init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil,
                                            queue: .main) { [weak self] note in self?.interrupted(note) })
        observers.append(center.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine,
                                            queue: .main) { [weak self] _ in self?.restart("audio route changed") })
    }

    func start() {
        guard !running else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            let silence = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 44_100)!
            silence.frameLength = 44_100                      // one second of zeros, looped
            try engine.start()
            player.scheduleBuffer(silence, at: nil, options: .loops)
            player.play()
            running = true
            Log.shared.add("staying awake in the background")
        } catch {
            Log.shared.add("could not stay awake: \(error.localizedDescription)")
        }
    }

    func stop() {
        guard running else { return }
        player.stop()
        engine.stop()
        running = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func restart(_ why: String) {
        guard running else { return }
        Log.shared.add("\(why): restarting the keep-awake audio")
        running = false
        player.stop()
        engine.stop()
        start()
    }

    private func interrupted(_ note: Notification) {
        guard running,
              let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
        if type == .began {
            Log.shared.add("audio interrupted (another call or app)")
        } else {
            restart("interruption ended")
        }
    }
}
