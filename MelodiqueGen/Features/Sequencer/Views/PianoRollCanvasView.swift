import SwiftUI

// MARK: - PianoRollCanvasView

/// A high-performance piano roll visualizer built on `Canvas` (CoreGraphics).
///
/// Renders a grid, note events, octave labels, and a playhead indicator.
/// Uses `TimelineView(.animation)` during playback for smooth 60 fps updates
/// and falls back to static rendering when stopped to conserve battery.
///
/// All drawing is performed in a single `Canvas` closure with zero per-frame
/// heap allocations — paths and rects are value types on the stack.
struct PianoRollCanvasView: View {

    // MARK: - Input Parameters

    /// The note events to display in the piano roll.
    let events: [SequenceEvent]

    /// Total duration of the sequence in beats.
    let totalBeats: Double

    /// The MIDI note range visible in the piano roll (e.g. 48...84).
    let noteRange: ClosedRange<Int>

    /// The current playback position in beats.
    let currentBeat: Double

    /// Whether the sequencer is actively playing.
    let isPlaying: Bool

    /// IDs of notes that are currently sounding (used for glow highlighting).
    let activeNoteIDs: Set<UUID>

    // MARK: - Constants

    /// Width reserved on the left for note labels.
    private let labelColumnWidth: CGFloat = 28

    /// Natural note names for label rendering (sharps/flats are skipped).
    private static let naturalNoteLabels: [Int: String] = [
        0: "C", 2: "D", 4: "E", 5: "F", 7: "G", 9: "A", 11: "B"
    ]

    // MARK: - Body

    var body: some View {
        Group {
            if isPlaying {
                TimelineView(.animation) { _ in
                    canvas
                }
            } else {
                canvas
            }
        }
        .accessibilityLabel("Piano roll with \(events.count) notes")
    }

    // MARK: - Canvas

    private var canvas: some View {
        Canvas { context, size in
            // ── Dimensions ──────────────────────────────────────────
            let noteCount = noteRange.count
            guard noteCount > 0, totalBeats > 0 else { return }

            let drawableWidth = size.width - labelColumnWidth
            let rowHeight = size.height / CGFloat(noteCount)
            let beatWidth = drawableWidth / CGFloat(totalBeats)

            // ── Background Grid ─────────────────────────────────────
            drawHorizontalGridLines(
                context: &context,
                size: size,
                noteCount: noteCount,
                rowHeight: rowHeight
            )
            drawVerticalGridLines(
                context: &context,
                size: size,
                beatWidth: beatWidth,
                drawableWidth: drawableWidth
            )

            // ── Note Labels (Y-axis) ───────────────────────────────
            drawNoteLabels(
                context: &context,
                size: size,
                noteCount: noteCount,
                rowHeight: rowHeight
            )

            // ── Note Events ─────────────────────────────────────────
            drawNoteEvents(
                context: &context,
                size: size,
                rowHeight: rowHeight,
                beatWidth: beatWidth
            )

            // ── Playhead ────────────────────────────────────────────
            if isPlaying {
                drawPlayhead(
                    context: &context,
                    size: size,
                    beatWidth: beatWidth
                )
            }
        }
        .drawingGroup() // Flatten into a Metal-backed bitmap for extra perf.
    }

    // MARK: - Grid Drawing

    /// Draws horizontal row separators — thin lines for every note,
    /// slightly brighter lines on every C (octave boundary).
    private func drawHorizontalGridLines(
        context: inout GraphicsContext,
        size: CGSize,
        noteCount: Int,
        rowHeight: CGFloat
    ) {
        for i in 0...noteCount {
            let y = CGFloat(i) * rowHeight
            let midiNote = noteRange.upperBound - i

            // Determine if this row boundary sits on a C.
            let isOctaveBoundary = (midiNote % 12 == 0)

            let lineColor: Color = isOctaveBoundary
                ? .white.opacity(0.15)
                : .white.opacity(0.08)
            let lineWidth: CGFloat = isOctaveBoundary ? 1.0 : 0.5

            var path = Path()
            path.move(to: CGPoint(x: labelColumnWidth, y: y))
            path.addLine(to: CGPoint(x: size.width, y: y))

            context.stroke(
                path,
                with: .color(lineColor),
                lineWidth: lineWidth
            )
        }
    }

    /// Draws vertical beat lines — thin on every beat, thicker on downbeats
    /// (every 4 beats for 4/4 time).
    private func drawVerticalGridLines(
        context: inout GraphicsContext,
        size: CGSize,
        beatWidth: CGFloat,
        drawableWidth: CGFloat
    ) {
        let totalBeatCount = Int(totalBeats)

        for beat in 0...totalBeatCount {
            let x = labelColumnWidth + CGFloat(beat) * beatWidth
            guard x <= labelColumnWidth + drawableWidth else { break }

            let isDownbeat = (beat % 4 == 0)
            let lineColor: Color = isDownbeat
                ? .white.opacity(0.18)
                : .white.opacity(0.10)
            let lineWidth: CGFloat = isDownbeat ? 1.0 : 0.5

            var path = Path()
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x, y: size.height))

            context.stroke(
                path,
                with: .color(lineColor),
                lineWidth: lineWidth
            )
        }
    }

    // MARK: - Note Labels

    /// Draws pitch labels on the left axis for natural notes only
    /// (C, D, E, F, G, A, B). Sharps and flats are skipped.
    private func drawNoteLabels(
        context: inout GraphicsContext,
        size: CGSize,
        noteCount: Int,
        rowHeight: CGFloat
    ) {
        for midiNote in noteRange {
            let pitchClass = midiNote % 12

            guard let labelText = Self.naturalNoteLabels[pitchClass] else {
                continue // Skip sharps/flats.
            }

            let octave = (midiNote / 12) - 1
            let displayText = "\(labelText)\(octave)"

            // Y position — higher MIDI notes are drawn nearer the top.
            let rowIndex = noteRange.upperBound - midiNote
            let y = CGFloat(rowIndex) * rowHeight + rowHeight * 0.5

            let text = context.resolve(
                Text(displayText)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.40))
            )
            let textSize = text.measure(in: CGSize(width: labelColumnWidth, height: rowHeight))

            context.draw(
                text,
                at: CGPoint(
                    x: (labelColumnWidth - textSize.width) * 0.5 + textSize.width * 0.5,
                    y: y
                )
            )
        }
    }

    // MARK: - Note Events

    /// Renders each `SequenceEvent` as a rounded rectangle colored by pitch
    /// class, with opacity scaled by velocity. Active notes receive a glow
    /// highlight and slight size increase.
    private func drawNoteEvents(
        context: inout GraphicsContext,
        size: CGSize,
        rowHeight: CGFloat,
        beatWidth: CGFloat
    ) {
        for event in events {
            let midiNote = event.note.midiNoteNumber

            // Skip events outside the visible range.
            guard noteRange.contains(midiNote) else { continue }

            // ── Position & Dimensions ──────────────────────────────
            let x = labelColumnWidth + CGFloat(event.startBeat) * beatWidth
            let width = max(CGFloat(event.duration) * beatWidth, 2) // min 2pt so tiny notes stay visible
            let rowIndex = noteRange.upperBound - midiNote
            let noteHeight = rowHeight * 0.8
            let y = CGFloat(rowIndex) * rowHeight + (rowHeight - noteHeight) * 0.5

            let isActive = activeNoteIDs.contains(event.id)

            // ── Color ──────────────────────────────────────────────
            let pitchClass = event.note.name.rawValue
            let baseColor = AppTheme.noteColors[pitchClass]
            let opacity = 0.5 + (event.velocity * 0.5)

            // ── Active Glow ────────────────────────────────────────
            if isActive {
                let glowHeight = noteHeight * 1.1
                let glowY = CGFloat(rowIndex) * rowHeight + (rowHeight - glowHeight) * 0.5
                let glowRect = CGRect(x: x - 1, y: glowY - 1, width: width + 2, height: glowHeight + 2)
                let glowPath = RoundedRectangle(cornerRadius: 5).path(in: glowRect)

                var glowContext = context
                glowContext.addFilter(.blur(radius: 4))
                glowContext.fill(glowPath, with: .color(baseColor.opacity(opacity * 0.6)))
            }

            // ── Note Rectangle ─────────────────────────────────────
            let activeHeight = noteHeight * 1.1
            let adjustedY = isActive
                ? CGFloat(rowIndex) * rowHeight + (rowHeight - activeHeight) * 0.5
                : y
            let finalRect = CGRect(x: x, y: adjustedY, width: width, height: isActive ? activeHeight : noteHeight)

            let notePath = RoundedRectangle(cornerRadius: 4).path(in: finalRect)

            if isActive {
                // Brighter fill for active notes.
                var brightContext = context
                brightContext.addFilter(.brightness(0.3))
                brightContext.fill(notePath, with: .color(baseColor.opacity(opacity)))
            } else {
                context.fill(notePath, with: .color(baseColor.opacity(opacity)))
            }
        }
    }

    // MARK: - Playhead

    /// Draws the playhead indicator — a vertical line with a small triangular
    /// marker at the top and a subtle glow.
    private func drawPlayhead(
        context: inout GraphicsContext,
        size: CGSize,
        beatWidth: CGFloat
    ) {
        let x = labelColumnWidth + CGFloat(currentBeat) * beatWidth

        // Guard against drawing outside the canvas.
        guard x >= labelColumnWidth, x <= size.width else { return }

        // ── Glow line (behind) ──────────────────────────────────
        var glowPath = Path()
        glowPath.move(to: CGPoint(x: x, y: 0))
        glowPath.addLine(to: CGPoint(x: x, y: size.height))

        var glowContext = context
        glowContext.addFilter(.blur(radius: 4))
        glowContext.stroke(
            glowPath,
            with: .color(AppTheme.primary.opacity(0.5)),
            lineWidth: 3
        )

        // ── Main line ───────────────────────────────────────────
        var linePath = Path()
        linePath.move(to: CGPoint(x: x, y: 0))
        linePath.addLine(to: CGPoint(x: x, y: size.height))

        context.stroke(
            linePath,
            with: .color(AppTheme.primary),
            lineWidth: 2
        )

        // ── Top triangle marker ─────────────────────────────────
        let triangleSize: CGFloat = 5
        var triangle = Path()
        triangle.move(to: CGPoint(x: x - triangleSize, y: 0))
        triangle.addLine(to: CGPoint(x: x + triangleSize, y: 0))
        triangle.addLine(to: CGPoint(x: x, y: triangleSize * 1.5))
        triangle.closeSubpath()

        context.fill(triangle, with: .color(AppTheme.primary))
    }
}

// MARK: - Preview

#Preview("Piano Roll — Static") {
    let sampleEvents: [SequenceEvent] = [
        SequenceEvent(id: UUID(), note: Note(name: .C, octave: 4), startBeat: 0, duration: 1, velocity: 0.8),
        SequenceEvent(id: UUID(), note: Note(name: .E, octave: 4), startBeat: 1, duration: 0.5, velocity: 0.6),
        SequenceEvent(id: UUID(), note: Note(name: .G, octave: 4), startBeat: 1.5, duration: 0.5, velocity: 0.9),
        SequenceEvent(id: UUID(), note: Note(name: .A, octave: 4), startBeat: 2, duration: 1, velocity: 0.7),
        SequenceEvent(id: UUID(), note: Note(name: .D, octave: 5), startBeat: 3, duration: 0.5, velocity: 0.5),
        SequenceEvent(id: UUID(), note: Note(name: .B, octave: 4), startBeat: 3.5, duration: 0.5, velocity: 1.0),
    ]

    PianoRollCanvasView(
        events: sampleEvents,
        totalBeats: 4,
        noteRange: 48...72,
        currentBeat: 1.5,
        isPlaying: false,
        activeNoteIDs: [sampleEvents[0].id]
    )
    .frame(height: 300)
    .background(AppTheme.backgroundGradient)
}
