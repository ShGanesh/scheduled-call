import AVFoundation
import CallKit

/// Shows the system incoming-call screen and handles answer / decline / hang up.
/// Test build: once answered, a soft beep every two seconds confirms that call audio works.
final class CallController: NSObject, CXProviderDelegate, ObservableObject {
    @Published private(set) var inCall = false
    private let provider: CXProvider
    private let callController = CXCallController()
    private var current: UUID?
    private var answered = false
    private let beep = Beeper()

    override init() {
        let config = CXProviderConfiguration()
        config.supportsVideo = false
        config.maximumCallGroups = 1
        config.maximumCallsPerCallGroup = 1
        config.supportedHandleTypes = [.generic]
        config.includesCallsInRecents = true
        provider = CXProvider(configuration: config)
        super.init()
        provider.setDelegate(self, queue: nil)
    }

    func ring(name: String, completion: @escaping (Error?) -> Void) {
        let id = UUID()
        current = id
        answered = false
        let update = CXCallUpdate()
        update.remoteHandle = CXHandle(type: .generic, value: name)
        update.localizedCallerName = name
        update.hasVideo = false
        update.supportsHolding = false
        update.supportsGrouping = false
        update.supportsUngrouping = false
        update.supportsDTMF = false
        provider.reportNewIncomingCall(with: id, update: update) { error in
            if error != nil { self.current = nil }
            completion(error)
        }
    }

    func hangUp() {
        guard let id = current else { return }
        callController.request(CXTransaction(action: CXEndCallAction(call: id))) { error in
            if let error { Log.shared.add("hang up failed: \(error.localizedDescription)") }
        }
    }

    // MARK: CXProviderDelegate

    func providerDidReset(_ provider: CXProvider) {
        beep.stop()
        current = nil
        setInCall(false)
        Log.shared.add("call system reset")
    }

    func provider(_ provider: CXProvider, perform action: CXAnswerCallAction) {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playAndRecord, mode: .voiceChat, options: [])
        } catch {
            Log.shared.add("audio setup failed: \(error.localizedDescription)")
        }
        answered = true
        setInCall(true)
        Log.shared.add("answered")
        action.fulfill()
    }

    func provider(_ provider: CXProvider, perform action: CXEndCallAction) {
        beep.stop()
        Log.shared.add(answered ? "call ended" : "declined")
        current = nil
        setInCall(false)
        action.fulfill()
    }

    func provider(_ provider: CXProvider, didActivate audioSession: AVAudioSession) {
        Log.shared.add("call audio on")
        beep.start()
    }

    func provider(_ provider: CXProvider, didDeactivate audioSession: AVAudioSession) {
        beep.stop()
    }

    private func setInCall(_ value: Bool) {
        DispatchQueue.main.async { self.inCall = value }
    }
}

/// A quiet 440 Hz beep, 0.15 s every 2 s.
final class Beeper {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!

    init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
    }

    func start() {
        let frames = AVAudioFrameCount(2 * 44_100)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let samples = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = frames
        let beepFrames = Int(0.15 * 44_100)
        for i in 0..<Int(frames) {
            samples[i] = i < beepFrames ? 0.15 * sin(2 * .pi * 440 * Float(i) / 44_100) : 0
        }
        do {
            try engine.start()
            player.scheduleBuffer(buffer, at: nil, options: .loops)
            player.play()
        } catch {
            Log.shared.add("test beep failed: \(error.localizedDescription)")
        }
    }

    func stop() {
        player.stop()
        engine.stop()
    }
}
