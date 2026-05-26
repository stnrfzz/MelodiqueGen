import AVFoundation
import Foundation

/// Owns the `AVAudioEngine` lifecycle and bridges the `Synthesizer`
/// into Core Audio's real-time render callback via `AVAudioSourceNode`.
///
/// Thread safety: the class is `@unchecked Sendable` because
/// `AVAudioEngine` is not itself Sendable, but we guarantee all
/// mutations happen on the main actor or under controlled sequencing.
final class AudioEngine: AudioEngineProviding, @unchecked Sendable {

    // MARK: - Dependencies

    let synthesizer: Synthesizer

    // MARK: - Core Audio objects

    private var engine: AVAudioEngine?
    private var sourceNode: AVAudioSourceNode?

    // MARK: - Waveform visualisation tap

    /// Called on an internal Core Audio thread with the latest rendered
    /// samples. The ViewModel can use this to drive waveform / spectrum
    /// visualisations. Dispatch to main before touching any UI state.
    var waveformCallback: (([Float]) -> Void)?

    // MARK: - Notification observers

    private var interruptionObserver: NSObjectProtocol?
    private var routeChangeObserver: NSObjectProtocol?

    // MARK: - Init

    init(synthesizer: Synthesizer = Synthesizer()) {
        self.synthesizer = synthesizer
    }

    deinit {
        stop()
        if let interruptionObserver {
            NotificationCenter.default.removeObserver(interruptionObserver)
        }
        if let routeChangeObserver {
            NotificationCenter.default.removeObserver(routeChangeObserver)
        }
    }

    // MARK: - AudioEngineProviding

    var isRunning: Bool {
        engine?.isRunning ?? false
    }

    func start() throws {
        // ── 1. Audio session ────────────────────────────────────────
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default)
        try session.setActive(true)

        // ── 2. Engine + source node ─────────────────────────────────
        let audioEngine = AVAudioEngine()

        let sampleRate = session.sampleRate
        let synth = synthesizer

        let node = AVAudioSourceNode { _, _, frameCount, bufferList -> OSStatus in
            let ablPointer = UnsafeMutableAudioBufferListPointer(bufferList)
            guard let buffer = ablPointer.first?.mData?.assumingMemoryBound(to: Float.self) else {
                return noErr
            }
            synth.renderSamples(
                frameCount: Int(frameCount),
                sampleRate: sampleRate,
                buffer: buffer
            )
            return noErr
        }

        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!

        audioEngine.attach(node)
        audioEngine.connect(node, to: audioEngine.mainMixerNode, format: format)

        // ── 3. Waveform tap (for visualiser) ────────────────────────
        audioEngine.mainMixerNode.installTap(
            onBus: 0,
            bufferSize: 1024,
            format: nil
        ) { [weak self] pcmBuffer, _ in
            guard let self,
                  let channelData = pcmBuffer.floatChannelData else { return }
            let frameLength = Int(pcmBuffer.frameLength)
            let samples = Array(UnsafeBufferPointer(
                start: channelData.pointee,
                count: frameLength
            ))
            self.waveformCallback?(samples)
        }

        // ── 4. Prepare & start ──────────────────────────────────────
        audioEngine.prepare()
        try audioEngine.start()

        self.engine = audioEngine
        self.sourceNode = node

        // ── 5. System notifications ─────────────────────────────────
        observeInterruptions()
        observeRouteChanges()
    }

    func stop() {
        engine?.mainMixerNode.removeTap(onBus: 0)
        engine?.stop()
        engine = nil
        sourceNode = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: - Notification handling

    private func observeInterruptions() {
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: nil
        ) { [weak self] notification in
            guard let self,
                  let userInfo = notification.userInfo,
                  let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: typeValue) else { return }

            switch type {
            case .began:
                self.engine?.stop()

            case .ended:
                guard let optionsValue = userInfo[AVAudioSessionInterruptionOptionKey] as? UInt else { return }
                let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)
                if options.contains(.shouldResume) {
                    try? self.engine?.start()
                }

            @unknown default:
                break
            }
        }
    }

    private func observeRouteChanges() {
        routeChangeObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance(),
            queue: nil
        ) { [weak self] notification in
            guard let self,
                  let userInfo = notification.userInfo,
                  let reasonValue = userInfo[AVAudioSessionRouteChangeReasonKey] as? UInt,
                  let reason = AVAudioSession.RouteChangeReason(rawValue: reasonValue) else { return }

            switch reason {
            case .oldDeviceUnavailable:
                // Headphones unplugged — restart engine to route to speaker.
                self.engine?.stop()
                try? self.engine?.start()
            default:
                break
            }
        }
    }
}
