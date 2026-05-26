import Foundation

// MARK: - SeededRandomNumberGenerator

/// A fast, statistically high-quality PRNG using the xoshiro256** algorithm.
/// State is expanded from a single UInt64 seed using SplitMix64.
struct SeededRandomNumberGenerator: RandomNumberGenerator, Sendable {
    private var state: (UInt64, UInt64, UInt64, UInt64)

    init(seed: UInt64) {
        // SplitMix64 expansion: transforms one seed into 4 independent state words.
        var s = seed
        func splitMix64Next() -> UInt64 {
            s &+= 0x9E3779B97F4A7C15
            var z = s
            z = (z ^ (z &>> 30)) &* 0xBF58476D1CE4E5B9
            z = (z ^ (z &>> 27)) &* 0x94D049BB133111EB
            return z ^ (z &>> 31)
        }
        state = (splitMix64Next(), splitMix64Next(), splitMix64Next(), splitMix64Next())
    }

    mutating func next() -> UInt64 {
        // xoshiro256** core algorithm.
        let result = rotateLeft(state.1 &* 5, by: 7) &* 9
        let t = state.1 &<< 17
        state.2 ^= state.0
        state.3 ^= state.1
        state.1 ^= state.2
        state.0 ^= state.3
        state.2 ^= t
        state.3 = rotateLeft(state.3, by: 45)
        return result
    }

    private func rotateLeft(_ x: UInt64, by k: Int) -> UInt64 {
        return (x &<< k) | (x &>> (64 - k))
    }
}

// MARK: - ProbabilityEngine

/// A deterministic, seedable engine for probabilistic decisions in melody generation.
/// Being a struct guarantees value semantics: each copy has its own independent RNG state.
struct ProbabilityEngine: Sendable {
    private var rng: SeededRandomNumberGenerator

    init(seed: UInt64) {
        self.rng = SeededRandomNumberGenerator(seed: seed)
    }

    /// Picks an item from a weighted list. Weights need not sum to 1.
    mutating func weightedChoice<T>(from options: [(item: T, weight: Double)]) -> T {
        precondition(!options.isEmpty, "Options must not be empty")
        let totalWeight = options.reduce(0.0) { $0 + $1.weight }
        let threshold = randomDouble(in: 0.0...totalWeight)
        var accumulated = 0.0
        for option in options {
            accumulated += option.weight
            if threshold <= accumulated {
                return option.item
            }
        }
        return options.last!.item
    }

    /// Returns true with the given probability (0.0...1.0).
    mutating func shouldTrigger(probability: Double) -> Bool {
        return randomDouble(in: 0.0...1.0) < probability
    }

    /// Returns a Gaussian-distributed random number using the Box-Muller transform.
    mutating func gaussianRandom(mean: Double, stdDev: Double) -> Double {
        let u1 = randomDouble(in: Double.leastNormalMagnitude...1.0)
        let u2 = randomDouble(in: 0.0...1.0)
        let z = Foundation.sqrt(-2.0 * Foundation.log(u1)) * Foundation.cos(2.0 * .pi * u2)
        return mean + stdDev * z
    }

    /// Returns a uniformly distributed Double in the given closed range.
    mutating func randomDouble(in range: ClosedRange<Double>) -> Double {
        let raw = Double(rng.next()) / Double(UInt64.max)
        return range.lowerBound + raw * (range.upperBound - range.lowerBound)
    }

    /// Returns a uniformly distributed Int in the given closed range.
    mutating func randomInt(in range: ClosedRange<Int>) -> Int {
        let span = range.upperBound - range.lowerBound
        guard span > 0 else { return range.lowerBound }
        return range.lowerBound + Int(rng.next() % UInt64(span + 1))
    }
}
