// Oscillator.swift
// MelodiqueGen
//
// Real-time waveform oscillator for the audio render thread.
// No Foundation import — this type lives on the audio thread where
// zero framework calls are permitted.
import Darwin

// MARK: - WaveformType

/// Available oscillator waveform shapes.
public enum WaveformType: String, CaseIterable, Sendable, Codable, Identifiable {
    case sine
    case triangle
    case sawtooth
    case square
    case noise

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .sine: return "Sine"
        case .triangle: return "Triangle"
        case .sawtooth: return "Sawtooth"
        case .square: return "Square"
        case .noise: return "Noise"
        }
    }

    public var sfSymbolName: String {
        switch self {
        case .sine: return "waveform.path"
        case .triangle: return "triangle"
        case .sawtooth: return "waveform"
        case .square: return "square"
        case .noise: return "waveform.path.ecg.rectangle"
        }
    }
}

// MARK: - Oscillator

/// Band-limited-naive oscillator that generates one sample at a time.
///
/// Designed for the audio render thread:
/// - Zero allocations in `nextSample`
/// - Zero Foundation/UIKit calls
/// - Only basic Double/Float arithmetic
///
/// Marked `@unchecked Sendable` because synchronisation is the
/// responsibility of the owning `Synthesizer` (via `os_unfair_lock`).
public final class Oscillator: @unchecked Sendable {
    public var frequency: Double = 440.0
    public var amplitude: Double = 1.0
    public var waveformType: WaveformType = .sine
    
    // Pitch envelope for percussive sounds (e.g. kicks)
    public var pitchDecay: Double = 0.0 // Rate of pitch drop
    public var currentFrequency: Double = 440.0

    private var phase: Double = 0.0
    private var noiseState: UInt32 = 1

    public init(waveformType: WaveformType = .sine) {
        self.waveformType = waveformType
    }
    
    @inline(__always)
    private func nextNoise() -> Double {
        noiseState = noiseState &* 1664525 &+ 1013904223
        return (Double(noiseState) / Double(UInt32.max)) * 2.0 - 1.0
    }

    /// Generates the next sample and advances the phase accumulator.
    ///
    /// Called 44 100+ times per second per voice — must be allocation-free.
    @inline(__always)
    public func nextSample(sampleRate: Double) -> Float {
        if pitchDecay > 0.0 {
            currentFrequency *= (1.0 - (pitchDecay / sampleRate))
            if currentFrequency < 20.0 { currentFrequency = 20.0 }
        }

        let phaseIncrement = currentFrequency / sampleRate
        phase += phaseIncrement

        if phase >= 1.0 {
            phase -= 1.0
        }

        let sample: Double = switch waveformType {
        case .sine:     sin(phase * 2.0 * .pi)
        case .triangle: 2.0 * abs(2.0 * phase - 1.0) - 1.0
        case .sawtooth:  2.0 * phase - 1.0
        case .square:   phase < 0.5 ? 1.0 : -1.0
        case .noise:    nextNoise()
        }

        return Float(sample * amplitude)
    }

    public func reset() {
        phase = 0.0
        currentFrequency = frequency
    }
}
