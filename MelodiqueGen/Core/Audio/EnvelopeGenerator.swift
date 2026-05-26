// EnvelopeGenerator.swift
// MelodiqueGen
//
// ADSR envelope generator for the audio render thread.
// No Foundation import — this type lives on the audio thread where
// zero framework calls are permitted.

// MARK: - EnvelopeParameters

/// ADSR timing and level configuration.
///
/// All time values are in seconds. `sustain` is a level (0–1).
public struct EnvelopeParameters: Sendable, Codable, Hashable {
    public var attack: Double
    public var decay: Double
    public var sustain: Double
    public var release: Double

    public init(attack: Double = 0.01, decay: Double = 0.1, sustain: Double = 0.7, release: Double = 0.3) {
        self.attack = attack
        self.decay = decay
        self.sustain = sustain
        self.release = release
    }

    public static let pluck = EnvelopeParameters(attack: 0.005, decay: 0.2, sustain: 0.3, release: 0.15)
    public static let pad = EnvelopeParameters(attack: 0.4, decay: 0.3, sustain: 0.8, release: 0.5)
    public static let staccato = EnvelopeParameters(attack: 0.005, decay: 0.05, sustain: 0.0, release: 0.05)
    public static let bell = EnvelopeParameters(attack: 0.001, decay: 0.5, sustain: 0.0, release: 0.8)
}

// MARK: - EnvelopeStage

public enum EnvelopeStage: Sendable {
    case idle
    case attack
    case decay
    case sustain
    case release
}

// MARK: - EnvelopeGenerator

/// Per-voice ADSR envelope that outputs one level sample at a time.
///
/// Designed for the audio render thread:
/// - Zero allocations in `nextLevel`
/// - Zero Foundation/UIKit calls
/// - Only basic Double/Float arithmetic
///
/// Marked `@unchecked Sendable` because synchronisation is the
/// responsibility of the owning `Synthesizer` (via `os_unfair_lock`).
///
/// ## Re-trigger behaviour
/// `noteOn()` does NOT reset `currentLevel`, enabling smooth
/// re-triggering when a voice is stolen mid-envelope. The attack
/// ramp is calibrated from the current level so it always takes
/// exactly `parameters.attack` seconds to reach 1.0.
public final class EnvelopeGenerator: @unchecked Sendable {
    public var parameters: EnvelopeParameters

    public private(set) var currentStage: EnvelopeStage = .idle

    private var currentLevel: Double = 0.0

    /// Level at the moment `noteOn()` was called — used to compute
    /// the per-sample attack increment so the ramp always takes
    /// exactly `parameters.attack` seconds regardless of starting level.
    private var attackStartLevel: Double = 0.0

    /// Level at the moment `noteOff()` was called — used to compute
    /// the per-sample release decrement so the ramp always takes
    /// exactly `parameters.release` seconds regardless of starting level.
    private var releaseStartLevel: Double = 0.0

    public init(parameters: EnvelopeParameters = EnvelopeParameters()) {
        self.parameters = parameters
    }

    /// Begin the attack stage. Does NOT reset `currentLevel` to
    /// allow smooth re-triggering from any envelope position.
    public func noteOn() {
        attackStartLevel = currentLevel
        currentStage = .attack
    }

    /// Begin the release stage (ramp to zero). No-op if already idle.
    public func noteOff() {
        if currentStage != .idle {
            releaseStartLevel = currentLevel
            currentStage = .release
        }
    }

    /// Returns the next envelope level and advances the internal state.
    ///
    /// Called 44 100+ times per second per voice — must be allocation-free.
    @inline(__always)
    public func nextLevel(sampleRate: Double) -> Float {
        switch currentStage {
        case .idle:
            return 0.0

        case .attack:
            let attackTime = max(parameters.attack, 0.00001)
            let range = 1.0 - attackStartLevel
            // Guard against zero-range (already at peak) to avoid division issues.
            if range <= 0.0 {
                currentLevel = 1.0
                currentStage = .decay
            } else {
                currentLevel += (range / sampleRate) / attackTime
                if currentLevel >= 1.0 {
                    currentLevel = 1.0
                    currentStage = .decay
                }
            }

        case .decay:
            let decayTime = max(parameters.decay, 0.00001)
            let decayRange = 1.0 - parameters.sustain
            currentLevel -= (decayRange / sampleRate) / decayTime
            if currentLevel <= parameters.sustain {
                currentLevel = parameters.sustain
                currentStage = .sustain
            }

        case .sustain:
            currentLevel = parameters.sustain

        case .release:
            let releaseTime = max(parameters.release, 0.00001)
            // Guard against zero starting level to avoid negative ramp.
            if releaseStartLevel <= 0.0 {
                currentLevel = 0.0
                currentStage = .idle
            } else {
                currentLevel -= (releaseStartLevel / sampleRate) / releaseTime
                if currentLevel <= 0.0 {
                    currentLevel = 0.0
                    currentStage = .idle
                }
            }
        }

        return Float(currentLevel)
    }

    public func reset() {
        currentStage = .idle
        currentLevel = 0.0
        attackStartLevel = 0.0
        releaseStartLevel = 0.0
    }

    @inline(__always)
    public var isActive: Bool {
        currentStage != .idle || currentLevel > 0.001
    }
}
