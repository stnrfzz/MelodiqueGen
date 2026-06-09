import Foundation
import os

/// 8-voice polyphonic synthesizer optimised for real-time rendering.
///
/// - `renderSamples` is called on the audio thread at 44 100 Hz.
///   It uses `os_unfair_lock_trylock` so it **never** blocks the
///   audio thread — if the lock is held it writes silence instead.
/// - `noteOn` / `noteOff` are called from the sequencer timer
///   queue and acquire the same lock with a blocking call (acceptable
///   on the .userInteractive queue).
final class Synthesizer: @unchecked Sendable {

    // MARK: - Voice

    private struct Voice {
        var oscillator: Oscillator
        var envelope: EnvelopeGenerator
        var midiNote: Int = -1
        var velocity: Double = 0.0
        var noteOnTime: UInt64 = 0
    }

    // MARK: - Constants

    static let voiceCount = 8

    // MARK: - State

    private var voices: [Voice]
    private var lock = os_unfair_lock()
    private var noteOnCounter: UInt64 = 0

    // MARK: - Public properties



    var masterVolume: Double = 0.8

    // MARK: - Init

    init() {
        voices = (0..<Synthesizer.voiceCount).map { _ in
            Voice(
                oscillator: Oscillator(),
                envelope: EnvelopeGenerator()
            )
        }
    }

    // MARK: - Note control

    func noteOn(midiNote: Int, velocity: Double) {
        os_unfair_lock_lock(&lock)
        defer { os_unfair_lock_unlock(&lock) }

        let voiceIndex = stealVoice()
        noteOnCounter += 1

        voices[voiceIndex].midiNote = midiNote
        voices[voiceIndex].velocity = velocity
        voices[voiceIndex].noteOnTime = noteOnCounter

        voices[voiceIndex].oscillator.amplitude = velocity

        switch midiNote {
        case 36: // Kick
            voices[voiceIndex].oscillator.waveformType = .sine
            voices[voiceIndex].oscillator.frequency = 150.0
            voices[voiceIndex].oscillator.pitchDecay = 400.0 // Fast drop
            voices[voiceIndex].envelope.parameters = .kick
        case 38: // Snare
            voices[voiceIndex].oscillator.waveformType = .noise
            voices[voiceIndex].oscillator.frequency = 1000.0
            voices[voiceIndex].oscillator.pitchDecay = 0.0
            voices[voiceIndex].envelope.parameters = .snare
        case 42: // Closed Hi-hat
            voices[voiceIndex].oscillator.waveformType = .noise
            voices[voiceIndex].oscillator.frequency = 8000.0
            voices[voiceIndex].oscillator.pitchDecay = 0.0
            voices[voiceIndex].envelope.parameters = .hihat
        default:
            // Fallback for other notes
            let frequency = 440.0 * pow(2.0, Double(midiNote - 69) / 12.0)
            voices[voiceIndex].oscillator.waveformType = .sine
            voices[voiceIndex].oscillator.frequency = frequency
            voices[voiceIndex].oscillator.pitchDecay = 0.0
            voices[voiceIndex].envelope.parameters = EnvelopeParameters()
        }

        voices[voiceIndex].oscillator.reset()
        voices[voiceIndex].envelope.noteOn()
    }

    func noteOff(midiNote: Int) {
        os_unfair_lock_lock(&lock)
        defer { os_unfair_lock_unlock(&lock) }

        for i in voices.indices {
            if voices[i].midiNote == midiNote &&
               voices[i].envelope.currentStage != .idle {
                voices[i].envelope.noteOff()
            }
        }
    }

    func allNotesOff() {
        os_unfair_lock_lock(&lock)
        defer { os_unfair_lock_unlock(&lock) }

        for i in voices.indices {
            voices[i].envelope.noteOff()
        }
    }

    // MARK: - Render (audio thread)

    /// Fills `buffer` with `frameCount` mono samples.
    ///
    /// Uses `os_unfair_lock_trylock` — if the lock is held by noteOn/Off
    /// the function writes silence and returns immediately, guaranteeing
    /// the audio thread is **never** blocked.
    func renderSamples(frameCount: Int, sampleRate: Double, buffer: UnsafeMutablePointer<Float>) {
        guard os_unfair_lock_trylock(&lock) else {
            // Lock contention — write silence to avoid blocking the audio thread.
            for frame in 0..<frameCount {
                buffer[frame] = 0
            }
            return
        }
        defer { os_unfair_lock_unlock(&lock) }

        let volume = Float(masterVolume)

        for frame in 0..<frameCount {
            var sample: Float = 0

            for i in voices.indices {
                guard voices[i].envelope.isActive else { continue }

                let oscSample = voices[i].oscillator.nextSample(sampleRate: sampleRate)
                let envLevel = voices[i].envelope.nextLevel(sampleRate: sampleRate)
                sample += oscSample * envLevel
            }

            // Clip to [-1, 1] after applying master volume.
            sample *= volume
            buffer[frame] = min(max(sample, -1.0), 1.0)
        }
    }

    // MARK: - Voice stealing (called under lock)

    /// Returns the index of the best voice to steal.
    ///
    /// Priority:
    /// 1. Idle voice
    /// 2. Voice in release stage
    /// 3. Voice with lowest velocity
    /// 4. Oldest voice (lowest noteOnTime)
    private func stealVoice() -> Int {
        // 1. Idle voice
        for i in voices.indices {
            if voices[i].envelope.currentStage == .idle {
                return i
            }
        }

        // 2. Voice in release
        for i in voices.indices {
            if voices[i].envelope.currentStage == .release {
                return i
            }
        }

        // 3. Lowest velocity, then 4. oldest
        var bestIndex = 0
        var bestVelocity = voices[0].velocity
        var bestTime = voices[0].noteOnTime

        for i in 1..<voices.count {
            if voices[i].velocity < bestVelocity ||
               (voices[i].velocity == bestVelocity && voices[i].noteOnTime < bestTime) {
                bestIndex = i
                bestVelocity = voices[i].velocity
                bestTime = voices[i].noteOnTime
            }
        }

        return bestIndex
    }
}
