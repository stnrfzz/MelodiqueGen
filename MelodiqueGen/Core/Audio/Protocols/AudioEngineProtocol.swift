import Foundation

/// Abstraction over the real-time audio rendering pipeline.
/// Conforming types own the AVAudioEngine lifecycle and expose
/// a minimal surface for start/stop control.
protocol AudioEngineProviding: AnyObject, Sendable {
    func start() throws
    func stop()
    var isRunning: Bool { get }
}
