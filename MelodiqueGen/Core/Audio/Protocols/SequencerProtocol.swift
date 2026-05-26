import Foundation

/// Abstraction over the beat-driven sequencer that schedules
/// noteOn/noteOff events from a `MelodicPattern`.
protocol SequencerProviding: AnyObject, Sendable {
    func play()
    func stop()
    func setPattern(_ pattern: MelodicPattern)

    var bpm: Double { get set }
    var isLooping: Bool { get set }
    var onBeatUpdate: ((Double) -> Void)? { get set }
    var onPlaybackStateChange: ((Bool) -> Void)? { get set }
}
