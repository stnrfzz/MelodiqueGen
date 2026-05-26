// MIDIExporterTests.swift
// MelodiqueGenTests
//
// Tests for the Standard MIDI File exporter.

import Testing
import Foundation
@testable import MelodiqueGen

@Suite("MIDIExporter Tests")
struct MIDIExporterTests {

    private let exporter = MIDIExporter()

    // MARK: - Helpers

    /// Creates a minimal `MelodicPattern` for testing.
    private func makePattern(
        events: [SequenceEvent] = [],
        bpm: Double = 120.0,
        measures: Int = 4
    ) -> MelodicPattern {
        MelodicPattern(
            id: UUID(),
            events: events,
            parameters: GeneratorParameters(
                scale: Scale(root: .C, type: .major),
                bpm: bpm,
                measures: measures
            ),
            createdAt: Date()
        )
    }

    /// Creates a single `SequenceEvent`.
    private func makeEvent(
        midiNote: Int = 60,
        startBeat: Double = 0.0,
        duration: Double = 1.0,
        velocity: Double = 0.8
    ) -> SequenceEvent {
        SequenceEvent(
            id: UUID(),
            note: Note(midiNoteNumber: midiNote),
            startBeat: startBeat,
            duration: duration,
            velocity: velocity
        )
    }

    // MARK: - Variable Length Quantity Encoding

    @Test("Variable length quantity encoding")
    func variableLengthQuantityEncoding() {
        // Single-byte values (0x00–0x7F)
        #expect(exporter.variableLengthQuantity(0x00) == [0x00])
        #expect(exporter.variableLengthQuantity(0x7F) == [0x7F])

        // Two-byte values
        #expect(exporter.variableLengthQuantity(0x80) == [0x81, 0x00])

        // Larger values
        #expect(exporter.variableLengthQuantity(0x3FFF) == [0xFF, 0x7F])
        #expect(exporter.variableLengthQuantity(0x1FFFFF) == [0xFF, 0xFF, 0x7F])
    }

    // MARK: - Header Validation

    @Test("Header starts with MThd magic bytes")
    func headerMagicBytes() throws {
        let pattern = makePattern()
        let data = try exporter.generateData(pattern: pattern)

        // MThd = 0x4D 0x54 0x68 0x64
        let magic = Array(data.prefix(4))
        #expect(magic == [0x4D, 0x54, 0x68, 0x64])
    }

    @Test("Header has correct structure")
    func headerStructure() throws {
        let pattern = makePattern()
        let data = try exporter.generateData(pattern: pattern)
        let bytes = Array(data)

        // Header must be at least 14 bytes
        #expect(bytes.count >= 14)

        // Bytes 4-7: header data length = 6
        #expect(bytes[4...7] == [0x00, 0x00, 0x00, 0x06][0...3])

        // Bytes 8-9: format = 0
        #expect(bytes[8] == 0x00)
        #expect(bytes[9] == 0x00)

        // Bytes 10-11: number of tracks = 1
        #expect(bytes[10] == 0x00)
        #expect(bytes[11] == 0x01)

        // Bytes 12-13: ticks per beat = 480 = 0x01E0
        #expect(bytes[12] == 0x01)
        #expect(bytes[13] == 0xE0)
    }

    // MARK: - Event Counting

    @Test("Single note produces correct event count")
    func singleNoteEventCount() throws {
        let event = makeEvent(midiNote: 60, startBeat: 0.0, duration: 1.0, velocity: 0.8)
        let pattern = makePattern(events: [event])
        let data = try exporter.generateData(pattern: pattern)
        let bytes = Array(data)

        // Count Note On (0x90) and Note Off (0x80) status bytes in the track data.
        // Track data starts at byte 22 (14 header + 4 MTrk + 4 length).
        // But the first event in the track is the tempo meta event, so we need
        // to scan for the actual MIDI channel messages.
        var noteOnCount = 0
        var noteOffCount = 0

        // Scan for status bytes in track data (after the header chunk + track header).
        // This is a simplified scan — in production you'd parse VLQ deltas properly.
        // But for a single-note test the structure is deterministic.
        let trackStart = 22  // 14 (MThd) + 4 ("MTrk") + 4 (length)
        guard bytes.count > trackStart else {
            Issue.record("Data too short to contain track events")
            return
        }

        for i in trackStart..<bytes.count {
            if bytes[i] == 0x90 { noteOnCount += 1 }
            if bytes[i] == 0x80 { noteOffCount += 1 }
        }

        #expect(noteOnCount == 1, "Expected exactly 1 Note On event")
        #expect(noteOffCount == 1, "Expected exactly 1 Note Off event")
    }

    // MARK: - Empty Pattern

    @Test("Empty pattern produces valid MIDI file")
    func emptyPatternProducesValidFile() throws {
        let pattern = makePattern(events: [])
        let data = try exporter.generateData(pattern: pattern)
        let bytes = Array(data)

        // Must start with MThd
        #expect(Array(bytes.prefix(4)) == [0x4D, 0x54, 0x68, 0x64])

        // Must contain MTrk
        let mtrkMagic: [UInt8] = [0x4D, 0x54, 0x72, 0x6B]
        let containsMTrk = bytes.indices.contains { i in
            i + 3 < bytes.count &&
            bytes[i] == mtrkMagic[0] &&
            bytes[i+1] == mtrkMagic[1] &&
            bytes[i+2] == mtrkMagic[2] &&
            bytes[i+3] == mtrkMagic[3]
        }
        #expect(containsMTrk, "Data must contain MTrk chunk")

        // Must end with End of Track: FF 2F 00 (preceded by delta = 00)
        let lastThree = Array(bytes.suffix(3))
        #expect(lastThree == [0xFF, 0x2F, 0x00], "Data must end with End of Track marker")
    }

    // MARK: - File Export

    @Test("Export to file creates readable file")
    func exportCreatesReadableFile() throws {
        let event = makeEvent(midiNote: 64, startBeat: 0.0, duration: 0.5, velocity: 1.0)
        let pattern = makePattern(events: [event])

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("MIDIExporterTest_\(UUID().uuidString).mid")

        defer { try? FileManager.default.removeItem(at: tempURL) }

        try exporter.export(pattern: pattern, to: tempURL)

        // Read back and verify magic bytes
        let readData = try Data(contentsOf: tempURL)
        let magic = Array(readData.prefix(4))
        #expect(magic == [0x4D, 0x54, 0x68, 0x64], "File must start with MThd")
        #expect(readData.count > 14, "File must contain more than just the header")
    }

    // MARK: - Velocity Mapping

    @Test("Velocity mapping is correct")
    func velocityMapping() {
        // Full velocity → 127
        #expect(MIDIExporter.velocityToByte(1.0) == 127)

        // Half velocity → 64
        #expect(MIDIExporter.velocityToByte(0.5) == 64)

        // Zero velocity → 1 (minimum audible, never 0 which means note-off)
        #expect(MIDIExporter.velocityToByte(0.0) == 1)
    }

    @Test("Velocity clamping handles out-of-range values")
    func velocityClamping() {
        // Values above 1.0 clamp to 127
        #expect(MIDIExporter.velocityToByte(1.5) == 127)

        // Negative values clamp to 1
        #expect(MIDIExporter.velocityToByte(-0.5) == 1)
    }

    // MARK: - Multi-Note Ordering

    @Test("Multiple notes are ordered by start beat")
    func multiNoteOrdering() throws {
        let events = [
            makeEvent(midiNote: 64, startBeat: 2.0, duration: 1.0, velocity: 0.8),
            makeEvent(midiNote: 60, startBeat: 0.0, duration: 1.0, velocity: 0.8),
            makeEvent(midiNote: 67, startBeat: 1.0, duration: 1.0, velocity: 0.8),
        ]
        let pattern = makePattern(events: events)
        let data = try exporter.generateData(pattern: pattern)
        let bytes = Array(data)

        // Find all Note On events (0x90) and extract their note numbers in order.
        let trackStart = 22
        var noteOnOrder: [UInt8] = []
        for i in trackStart..<(bytes.count - 2) {
            if bytes[i] == 0x90 {
                noteOnOrder.append(bytes[i + 1])
            }
        }

        // Notes should appear in chronological order: C4(60), G4(67), E4(64)
        #expect(noteOnOrder == [60, 67, 64], "Notes must be ordered by startBeat")
    }

    // MARK: - Big-Endian Helpers

    @Test("uint32BigEndian encoding")
    func uint32Encoding() {
        #expect(exporter.uint32BigEndian(0x00000006) == [0x00, 0x00, 0x00, 0x06])
        #expect(exporter.uint32BigEndian(0x01020304) == [0x01, 0x02, 0x03, 0x04])
        #expect(exporter.uint32BigEndian(0) == [0x00, 0x00, 0x00, 0x00])
    }

    @Test("uint16BigEndian encoding")
    func uint16Encoding() {
        #expect(exporter.uint16BigEndian(0x01E0) == [0x01, 0xE0])
        #expect(exporter.uint16BigEndian(0) == [0x00, 0x00])
        #expect(exporter.uint16BigEndian(1) == [0x00, 0x01])
    }
}
