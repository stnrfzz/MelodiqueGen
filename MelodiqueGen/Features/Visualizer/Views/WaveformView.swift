import SwiftUI

// MARK: - WaveformView

/// A real-time audio waveform visualizer built on `Canvas`.
///
/// Renders a mirrored waveform (above and below the center line)
/// with a vertical gradient fill from `AppTheme.primary` to clear.
/// Uses `TimelineView(.animation)` for smooth 60 fps redraws while
/// sample data is actively updating.
struct WaveformView: View {

    /// Raw audio samples from the engine's waveform tap.
    let data: [Float]

    /// Whether waveform animation should be active.
    let isAnimating: Bool

    // MARK: - Body

    var body: some View {
        Group {
            if isAnimating {
                TimelineView(.animation) { _ in
                    canvas
                }
            } else {
                canvas
            }
        }
        .accessibilityLabel("Audio waveform")
    }

    // MARK: - Canvas

    private var canvas: some View {
        Canvas { context, size in
            let width = size.width
            let height = size.height
            let midY = height / 2

            guard !data.isEmpty else { return }

            // Downsample to match pixel width for performance.
            let sampleCount = data.count
            let pointCount = max(Int(width), 1)
            let samplesPerPoint = max(sampleCount / pointCount, 1)

            // ── Build upper waveform path ────────────────────────────
            var upperPath = Path()
            upperPath.move(to: CGPoint(x: 0, y: midY))

            for i in 0..<pointCount {
                let sampleIndex = min(i * samplesPerPoint, sampleCount - 1)
                let sample = CGFloat(data[sampleIndex])
                let x = CGFloat(i) / CGFloat(pointCount) * width
                let y = midY - (sample * midY * 0.9) // 90% of half-height
                upperPath.addLine(to: CGPoint(x: x, y: y))
            }

            upperPath.addLine(to: CGPoint(x: width, y: midY))

            // ── Build lower (mirrored) waveform path ─────────────────
            var lowerPath = Path()
            lowerPath.move(to: CGPoint(x: 0, y: midY))

            for i in 0..<pointCount {
                let sampleIndex = min(i * samplesPerPoint, sampleCount - 1)
                let sample = CGFloat(data[sampleIndex])
                let x = CGFloat(i) / CGFloat(pointCount) * width
                let y = midY + (sample * midY * 0.9)
                lowerPath.addLine(to: CGPoint(x: x, y: y))
            }

            lowerPath.addLine(to: CGPoint(x: width, y: midY))

            // ── Close paths for filling ──────────────────────────────
            upperPath.closeSubpath()
            lowerPath.closeSubpath()

            // ── Gradient fill ────────────────────────────────────────
            let upperGradient = Gradient(colors: [
                AppTheme.primary.opacity(0.6),
                AppTheme.primary.opacity(0.1),
            ])
            let lowerGradient = Gradient(colors: [
                AppTheme.primary.opacity(0.1),
                AppTheme.primary.opacity(0.6),
            ])

            context.fill(
                upperPath,
                with: .linearGradient(
                    upperGradient,
                    startPoint: CGPoint(x: width / 2, y: 0),
                    endPoint: CGPoint(x: width / 2, y: midY)
                )
            )

            context.fill(
                lowerPath,
                with: .linearGradient(
                    lowerGradient,
                    startPoint: CGPoint(x: width / 2, y: midY),
                    endPoint: CGPoint(x: width / 2, y: height)
                )
            )

            // ── Center line stroke ───────────────────────────────────
            var centerLine = Path()
            centerLine.move(to: CGPoint(x: 0, y: midY))
            centerLine.addLine(to: CGPoint(x: width, y: midY))

            context.stroke(
                centerLine,
                with: .color(AppTheme.primary.opacity(0.3)),
                lineWidth: 0.5
            )
        }
        .drawingGroup()
    }
}

// MARK: - Preview

#Preview("Waveform — Sine") {
    let sineData: [Float] = (0..<256).map { i in
        sinf(Float(i) / 256.0 * .pi * 4)
    }

    WaveformView(data: sineData, isAnimating: false)
        .frame(height: 40)
        .padding()
        .background(AppTheme.backgroundGradient)
}
