// MARK: - Scale

/// Represents a specific musical scale (e.g., C Major, A Minor).
struct Scale: Identifiable, Codable, Hashable, Sendable {
    let root: NoteName
    let type: ScaleType

    var id: String { "\(root.displayName) \(type.displayName)" }

    /// Returns the notes of the scale in a specific octave.
    func notes(inOctave octave: Int) -> [Note] {
        return type.intervals.map { interval in
            let midiNote = (octave + 1) * 12 + root.rawValue + interval.rawValue
            return Note(midiNoteNumber: midiNote)
        }
    }

    /// Returns all notes of the scale within a range of octaves.
    func allNotes(fromOctave low: Int, toOctave high: Int) -> [Note] {
        var allNotes: [Note] = []
        for octave in low...high {
            allNotes.append(contentsOf: notes(inOctave: octave))
        }
        return allNotes.sorted()
    }

    /// Checks if a note belongs to the scale (ignoring octave).
    func contains(_ note: Note) -> Bool {
        let noteClasses = type.intervals.map { interval in
            (root.rawValue + interval.rawValue) % 12
        }
        return noteClasses.contains(note.name.rawValue)
    }

    /// Finds the nearest note in the scale to the given note.
    func nearestNote(to note: Note) -> Note {
        let availableNotes = allNotes(fromOctave: 0, toOctave: 8)
        guard let first = availableNotes.first else { return note }

        var closest = first
        var minDistance = abs(first.midiNoteNumber - note.midiNoteNumber)

        for scaleNote in availableNotes {
            let distance = abs(scaleNote.midiNoteNumber - note.midiNoteNumber)
            if distance < minDistance {
                minDistance = distance
                closest = scaleNote
            }
        }
        return closest
    }
}
