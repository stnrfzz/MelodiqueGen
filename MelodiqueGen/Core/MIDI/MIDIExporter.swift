// MIDIExporter.swift
// MelodiqueGen
//
// Exports a MelodicPattern as a Standard MIDI File (SMF) Format 0.
// Pure binary generation — no external dependencies.

import Foundation

/// Generates Standard MIDI Files (SMF Format 0) from a `MelodicPattern`.
///
/// The exporter writes raw binary data conforming to the MIDI 1.0 specification:
/// - Header chunk (MThd) with format, track count, and timing division
/// - Single track chunk (MTrk) containing tempo, note events, and end-of-track
///
/// All multi-byte integers are written big-endian per the MIDI spec.
/// Delta times use MIDI Variable Length Quantity (VLQ) encoding.
struct MIDIExporter: Sendable {

    /// Timing resolution: ticks per quarter note.
    private let ticksPerBeat: UInt16 = 480

    // MARK: - Public API

    /// Exports a pattern as a Standard MIDI File to the given URL.
    ///
    /// - Parameters:
    ///   - pattern: The melodic pattern to export.
    ///   - url: Destination file URL.
    /// - Throws: `AppError.midiExportFailure` if data generation or file writing fails.
    func export(pattern: GroovePattern, to url: URL) throws {
        let data: Data
        do {
            data = try generateData(pattern: pattern)
        } catch {
            throw AppError.midiExportFailure(underlying: error)
        }
        do {
            try data.write(to: url)
        } catch {
            throw AppError.midiExportFailure(underlying: error)
        }
    }

    /// Generates the raw bytes of a Standard MIDI File for the given pattern.
    ///
    /// - Parameter pattern: The melodic pattern to encode.
    /// - Returns: Complete SMF data ready to write to disk.
    /// - Throws: If the pattern contains invalid data.
    func generateData(pattern: GroovePattern) throws -> Data {
        var bytes: [UInt8] = []

        // ── Header chunk (MThd) ─────────────────────────────────────
        // "MThd" magic
        bytes.append(contentsOf: [0x4D, 0x54, 0x68, 0x64])
        // Header data length: always 6
        bytes.append(contentsOf: uint32BigEndian(6))
        // Format 0 (single track)
        bytes.append(contentsOf: uint16BigEndian(0))
        // Number of tracks: 1
        bytes.append(contentsOf: uint16BigEndian(1))
        // Ticks per quarter note
        bytes.append(contentsOf: uint16BigEndian(ticksPerBeat))

        // ── Track chunk (MTrk) ──────────────────────────────────────
        let trackData = generateTrackData(pattern: pattern)

        // "MTrk" magic
        bytes.append(contentsOf: [0x4D, 0x54, 0x72, 0x6B])
        // Track data length
        bytes.append(contentsOf: uint32BigEndian(UInt32(trackData.count)))
        bytes.append(contentsOf: trackData)

        return Data(bytes)
    }

    // MARK: - Track Data Generation

    /// Builds the raw byte content of the single track, including
    /// tempo meta event, note on/off pairs, and end-of-track marker.
    private func generateTrackData(pattern: GroovePattern) -> [UInt8] {
        var trackBytes: [UInt8] = []

        // ── Tempo meta event (delta = 0) ────────────────────────────
        // FF 51 03 tt tt tt  (microseconds per beat, 3 bytes)
        let bpm = max(pattern.parameters.bpm, 1.0)
        let microsPerBeat = UInt32(60_000_000.0 / bpm)

        trackBytes.append(contentsOf: variableLengthQuantity(0)) // delta = 0
        trackBytes.append(0xFF) // meta event
        trackBytes.append(0x51) // tempo type
        trackBytes.append(0x03) // data length = 3
        trackBytes.append(UInt8((microsPerBeat >> 16) & 0xFF))
        trackBytes.append(UInt8((microsPerBeat >> 8) & 0xFF))
        trackBytes.append(UInt8(microsPerBeat & 0xFF))

        // ── Build a flat timeline of note-on and note-off events ────
        // Each entry: (absoluteTick, eventType, midiNote, velocity)
        struct MIDIEvent: Comparable {
            let absoluteTick: UInt32
            /// 0 = note-off, 1 = note-on. Off sorts before On at the same tick
            /// so a re-triggered note releases before the new attack begins.
            let priority: Int
            let statusByte: UInt8
            let midiNote: UInt8
            let velocityByte: UInt8

            static func < (lhs: MIDIEvent, rhs: MIDIEvent) -> Bool {
                if lhs.absoluteTick != rhs.absoluteTick {
                    return lhs.absoluteTick < rhs.absoluteTick
                }
                return lhs.priority < rhs.priority
            }
        }

        let ticksPerBeatDouble = Double(ticksPerBeat)
        var midiEvents: [MIDIEvent] = []

        for event in pattern.events {
            let noteNumber = UInt8(clamping: event.midiNote)
            let velocityByte = Self.velocityToByte(event.velocity)

            let onTick = UInt32(event.startBeat * ticksPerBeatDouble)
            let offTick = UInt32(event.endBeat * ticksPerBeatDouble)

            midiEvents.append(MIDIEvent(
                absoluteTick: onTick,
                priority: 1,
                statusByte: 0x99,  // Note On, channel 9 (MIDI Channel 10)
                midiNote: noteNumber,
                velocityByte: velocityByte
            ))
            midiEvents.append(MIDIEvent(
                absoluteTick: offTick,
                priority: 0,
                statusByte: 0x89,  // Note Off, channel 9 (MIDI Channel 10)
                midiNote: noteNumber,
                velocityByte: 0x40  // Standard release velocity
            ))
        }

        midiEvents.sort()

        // ── Encode events with delta times ──────────────────────────
        var previousTick: UInt32 = 0

        for midiEvent in midiEvents {
            let delta = midiEvent.absoluteTick - previousTick
            previousTick = midiEvent.absoluteTick

            trackBytes.append(contentsOf: variableLengthQuantity(delta))
            trackBytes.append(midiEvent.statusByte)
            trackBytes.append(midiEvent.midiNote)
            trackBytes.append(midiEvent.velocityByte)
        }

        // ── End of Track meta event (delta = 0) ─────────────────────
        trackBytes.append(contentsOf: variableLengthQuantity(0))
        trackBytes.append(0xFF)
        trackBytes.append(0x2F)
        trackBytes.append(0x00)

        return trackBytes
    }

    // MARK: - Velocity Mapping

    /// Maps a normalized velocity (0.0–1.0) to a MIDI byte (1–127).
    ///
    /// - MIDI velocity 0 means note-off, so the minimum audible velocity is 1.
    /// - Values are linearly mapped: 0.0→1, 0.5→64, 1.0→127.
    static func velocityToByte(_ velocity: Double) -> UInt8 {
        let clamped = min(max(velocity, 0.0), 1.0)
        let mapped = 1.0 + clamped * 126.0
        return UInt8(clamping: Int(mapped.rounded()))
    }

    // MARK: - Binary Helpers

    /// Encodes a value as a MIDI Variable Length Quantity (VLQ).
    ///
    /// VLQ uses 7 bits per byte. The MSB is set to 1 on all bytes
    /// except the last, which has MSB = 0.
    func variableLengthQuantity(_ value: UInt32) -> [UInt8] {
        if value == 0 {
            return [0x00]
        }

        // Build bytes from LSB to MSB.
        var remaining = value
        var vlqBytes: [UInt8] = []

        vlqBytes.append(UInt8(remaining & 0x7F))
        remaining >>= 7

        while remaining > 0 {
            vlqBytes.append(UInt8((remaining & 0x7F) | 0x80))
            remaining >>= 7
        }

        // Reverse so MSB group comes first.
        return vlqBytes.reversed()
    }

    /// Encodes a UInt32 as 4 big-endian bytes.
    func uint32BigEndian(_ value: UInt32) -> [UInt8] {
        [
            UInt8((value >> 24) & 0xFF),
            UInt8((value >> 16) & 0xFF),
            UInt8((value >> 8) & 0xFF),
            UInt8(value & 0xFF),
        ]
    }

    /// Encodes a UInt16 as 2 big-endian bytes.
    func uint16BigEndian(_ value: UInt16) -> [UInt8] {
        [
            UInt8((value >> 8) & 0xFF),
            UInt8(value & 0xFF),
        ]
    }
}
