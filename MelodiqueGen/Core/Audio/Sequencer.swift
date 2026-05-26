import Foundation
import QuartzCore

/// Beat-driven sequencer that schedules noteOn/noteOff events from
/// a `MelodicPattern` against the `Synthesizer`.
///
/// Timing is driven by a 1 ms `DispatchSourceTimer` on a
/// `.userInteractive` queue and measured with `CACurrentMediaTime()`
/// (monotonic clock) for sample-accurate scheduling.
final class Sequencer: SequencerProviding, @unchecked Sendable {

    // MARK: - Dependencies

    let synthesizer: Synthesizer

    // MARK: - State

    private var pattern: MelodicPattern?
    private var timerSource: DispatchSourceTimer?
    private var startTime: Double = 0
    private var playedEventIndices: Set<Int> = []
    private var releasedEventIndices: Set<Int> = []
    private let timerQueue = DispatchQueue(
        label: "com.melodiquegen.sequencer.timer",
        qos: .userInteractive
    )

    // MARK: - Public properties

    var bpm: Double = 120
    var isLooping: Bool = true
    var onBeatUpdate: ((Double) -> Void)?
    var onPlaybackStateChange: ((Bool) -> Void)?

    // MARK: - Init

    init(synthesizer: Synthesizer) {
        self.synthesizer = synthesizer
    }

    // MARK: - SequencerProviding

    func setPattern(_ pattern: MelodicPattern) {
        self.pattern = pattern.sorted()
        bpm = pattern.parameters.bpm
    }

    func play() {
        guard let pattern else { return }

        // Reset playback state.
        startTime = CACurrentMediaTime()
        playedEventIndices = []
        releasedEventIndices = []

        let totalBeats = pattern.totalBeats
        let events = pattern.events

        // Create high-resolution timer.
        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: timerQueue)
        timer.schedule(
            deadline: .now(),
            repeating: .milliseconds(1),
            leeway: .microseconds(500)
        )

        timer.setEventHandler { [weak self] in
            guard let self else { return }

            let elapsed = CACurrentMediaTime() - self.startTime
            let currentBeat = elapsed * (self.bpm / 60.0)

            // ── End of pattern ──────────────────────────────────────
            if currentBeat >= totalBeats {
                if self.isLooping {
                    self.startTime = CACurrentMediaTime()
                    self.playedEventIndices = []
                    self.releasedEventIndices = []
                    self.synthesizer.allNotesOff()
                } else {
                    self.stop()
                }
                return
            }

            // ── Schedule note-on events ─────────────────────────────
            for (index, event) in events.enumerated() {
                guard !self.playedEventIndices.contains(index) else { continue }
                if event.startBeat <= currentBeat {
                    self.synthesizer.noteOn(
                        midiNote: event.note.midiNoteNumber,
                        velocity: event.velocity
                    )
                    self.playedEventIndices.insert(index)
                }
            }

            // ── Schedule note-off events ────────────────────────────
            for (index, event) in events.enumerated() {
                guard self.playedEventIndices.contains(index),
                      !self.releasedEventIndices.contains(index) else { continue }
                if event.endBeat <= currentBeat {
                    self.synthesizer.noteOff(midiNote: event.note.midiNoteNumber)
                    self.releasedEventIndices.insert(index)
                }
            }

            // ── UI callback (main thread) ───────────────────────────
            DispatchQueue.main.async {
                self.onBeatUpdate?(currentBeat)
            }
        }

        timerSource = timer
        DispatchQueue.main.async {
            self.onPlaybackStateChange?(true)
        }
        timer.resume()
    }

    func stop() {
        timerSource?.cancel()
        timerSource = nil
        synthesizer.allNotesOff()

        DispatchQueue.main.async { [weak self] in
            self?.onBeatUpdate?(0)
            self?.onPlaybackStateChange?(false)
        }
    }
}
